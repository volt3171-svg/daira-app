import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:gal/gal.dart';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:just_audio/just_audio.dart' show ProcessingState;
import 'package:permission_handler/permission_handler.dart'
    show openAppSettings;
import 'package:share_plus/share_plus.dart';
import 'package:provider/provider.dart';
import '../api.dart';
import '../voice_notes.dart';
import '../room_session.dart';
import 'voice_note_controls.dart';
import '../widgets.dart';
import '../glass_theme.dart';
import '../typing_bubble.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show RealtimeChannel, RealtimeChannelConfig;
import 'message_actions.dart';
import 'message_context_menu.dart';
import 'image_viewer.dart';
import 'ai.dart';
import 'people.dart';
import 'group_info_v2.dart';
import 'groups.dart' show GroupAvatar;
import 'open_profile.dart';
import 'post_screen.dart';
import 'profile.dart';
import '../strings.dart';

class UserSearchScreen extends StatefulWidget {
  const UserSearchScreen({super.key});
  @override
  State<UserSearchScreen> createState() => _UserSearchScreenState();
}

class _UserSearchScreenState extends State<UserSearchScreen> {
  List<dynamic> users = [];
  Timer? _t;
  @override
  void initState() {
    super.initState();
    load('');
  }

  Future<void> load(String q) async {
    try {
      final r = await context.read<AppState>().api.searchPeople(q);
      if (mounted) setState(() => users = r);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    return Scaffold(
      appBar: AppBar(title: Text(s.t('new_chat'))),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              decoration: InputDecoration(
                hintText: s.t('search'),
                prefixIcon: const Icon(Icons.search),
              ),
              onChanged: (q) {
                _t?.cancel();
                _t = Timer(const Duration(milliseconds: 300), () => load(q));
              },
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: users.length,
              itemBuilder: (_, i) {
                final u = users[i];
                return ListTile(
                  leading: Avatar(photo: u['photo'], name: u['name'], size: 46),
                  title: nameWithBadge(
                    '${u['name'] ?? ''}',
                    kind: '${u['verified_kind'] ?? ''}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    [
                      if ('${u['username'] ?? ''}'.isNotEmpty)
                        '@${u['username']}',
                      u['city'],
                      u['school'],
                    ].where((x) => x != null && '$x' != '').join(' · '),
                  ),
                  onTap: () async {
                    try {
                      final c = await s.api.startDm('${u['id']}');
                      if (!mounted) return;
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ChatScreen(
                            conv: {
                              'id': c,
                              'other_id': u['id'],
                              'name': u['name'],
                              'photo': u['photo'],
                            },
                          ),
                        ),
                      );
                    } catch (e) {
                      toast(context, s.err(e), kind: ToastKind.error);
                    }
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class ChatScreen extends StatefulWidget {
  final Map<String, dynamic> conv;
  final String? draft;
  const ChatScreen({super.key, required this.conv, this.draft});
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> with WidgetsBindingObserver {
  final _voice = VoiceCapture();
  final _player = VoicePlayback();
  final _drafts = <VoiceDraft>[];
  final _uploading = <String>{};
  Directory? _voiceDir;
  double uploadProgress = 0;
  bool _voiceReady = false;
  bool _holdingVoice = false;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && _voice.busy)
      unawaited(_finishVoice(cancel: true));
    // لو التطبيق راح للخلفية وإحنا بنكتب، بنبلّغ الطرف التاني إننا وقفنا.
    if (state != AppLifecycleState.resumed) _stopTyping();
  }

  /// قناة الكتابة: broadcast خاص بالمحادثة، والوصول ليها محكوم بعضوية المحادثة على السيرفر.
  void _subscribeTyping() {
    final s = context.read<AppState>();
    try {
      _typingCh?.unsubscribe();
      final ch = s.api.sb.channel(
        'typing:$cid',
        opts: const RealtimeChannelConfig(private: true),
      );
      ch.onBroadcast(
        event: 'typing',
        callback: (payload) {
          final uid = '${payload['uid'] ?? ''}';
          if (uid.isEmpty || uid == s.api.uid) return;
          _typingTimers.remove(uid)?.cancel();
          if (payload['stop'] == true) {
            if (mounted)
              setState(() {
                _typing.remove(uid);
                typingName = _typing.isEmpty ? null : _typing.values.first;
              });
            return;
          }
          if (!mounted) return;
          setState(() {
            _typing[uid] = '${payload['name'] ?? ''}';
            typingName = _typing.values.first;
          });
          // لو النت قطع أو الطرف التاني قفل التطبيق، الفقاعة بتتشال لوحدها.
          _typingTimers[uid] = Timer(const Duration(seconds: 4), () {
            if (!mounted) return;
            setState(() {
              _typing.remove(uid);
              typingName = _typing.isEmpty ? null : _typing.values.first;
            });
          });
        },
      );
      ch.subscribe();
      _typingCh = ch;
    } catch (_) {}
  }

  void _sendTypingPing() {
    final s = context.read<AppState>();
    try {
      _typingCh?.sendBroadcastMessage(
        event: 'typing',
        payload: {'uid': s.api.uid, 'name': s.me?['name'] ?? '', 'conv': cid},
      );
    } catch (_) {}
  }

  void _stopTyping() {
    final s = context.read<AppState>();
    try {
      _typingCh?.sendBroadcastMessage(
        event: 'typing',
        payload: {'uid': s.api.uid, 'stop': true, 'conv': cid},
      );
    } catch (_) {}
  }

  Future<void> _loadVoiceDrafts(AppState st) async {
    if (!voiceNotesEnabled) return;
    final user = st.me?['id'];
    if (user is! String || user.isEmpty) return;
    if (kIsWeb) {
      // الويب مالوش مسودات على الديسك: التسجيل بيعيش في الذاكرة لحد الإرسال.
      if (mounted) setState(() => _voiceReady = true);
      return;
    }
    try {
      final dir = await voiceDraftFolder(user, cid);
      final drafts = await loadVoiceDrafts(dir);
      if (!mounted) return;
      setState(() {
        _voiceDir = dir;
        _voiceReady = true;
        _drafts.addAll(drafts);
      });
    } catch (_) {}
  }

  Future<void> _startVoice() async {
    if (_readOnly || _voice.busy) return;
    if (!_voiceReady) await _loadVoiceDrafts(context.read<AppState>());
    if (!_voiceReady || !_holdingVoice || _readOnly || _voice.busy) return;
    if (RoomSession.active && !RoomSession.muted) {
      toast(context, T('room_voice_mute_first'));
      return;
    }
    inputFocus.unfocus();
    try {
      final ok = await _voice.start(_voiceDir, () => unawaited(_finishVoice()));
      if (!mounted) return;
      if (_voice.permissionDenied) {
        _micDeniedHint();
      } else if (_voice.permissionGrantedNow && !_holdingVoice) {
        toast(context, T('voice_note_mic_ready'));
      }
      if (ok && (!_holdingVoice || !mounted)) await _finishVoice(cancel: true);
    } catch (_) {
      if (mounted)
        toast(context, T('voice_note_record_failed'), kind: ToastKind.error);
    }
  }

  /// المايك مرفوض: رسالة واضحة وزرار يفتح إعدادات التطبيق بدل ما الزرار يبقى ميّت.
  void _micDeniedHint() {
    final m = ScaffoldMessenger.maybeOf(context);
    if (m == null) return;
    m.showSnackBar(
      SnackBar(
        content: Text(T('voice_note_mic_denied')),
        action: SnackBarAction(
          label: T('settings'),
          onPressed: () => unawaited(openAppSettings()),
        ),
      ),
    );
  }

  Future<void> _finishVoice({bool cancel = false}) async {
    final replyingTo = (replyTo?['id'] as num?)?.toInt();
    _holdingVoice = false;
    try {
      final draft = await _voice.finish(
        cancel: cancel || _readOnly,
        replyTo: replyingTo,
      );
      if (draft == null || !mounted) return;
      setState(() {
        _drafts.add(draft);
        if (replyTo?['id'] == replyingTo) replyTo = null;
      });
      await _sendVoice(draft);
    } catch (_) {
      if (mounted)
        toast(context, T('voice_note_record_failed'), kind: ToastKind.error);
    }
  }

  Future<void> _sendVoice(VoiceDraft draft) async {
    if (_readOnly || _uploading.contains(draft.id)) return;
    final st = context.read<AppState>();
    setState(() => _uploading.add(draft.id));
    Object? lastError;
    try {
      // محاولتين: لو النت قطع لحظة الرفع، المحاولة التانية بتنقذ الرسالة.
      for (var attempt = 0; attempt < 2; attempt++) {
        try {
          if (isGroup) await st.api.checkGroupSend(cid);
          final row = await st.api
              .sendVoiceNote(cid, draft)
              .timeout(const Duration(seconds: 40));
          await removeVoiceDraft(draft);
          if (!mounted) return;
          setState(() {
            if (!msgs.any((x) => x['id'] == row['id'])) msgs.add(row);
            _drafts.removeWhere((d) => d.id == draft.id);
          });
          return;
        } catch (e) {
          lastError = e;
          if (attempt == 0)
            await Future<void>.delayed(const Duration(milliseconds: 700));
        }
      }
      // فشلت مرتين: نقول السبب الحقيقي بدل «جرّب تاني» من غير تفسير.
      if (mounted) {
        toast(
          context,
          '${T('voice_note_send_failed')}: ${st.err(lastError ?? '')}',
          kind: ToastKind.error,
        );
      }
    } finally {
      if (mounted) setState(() => _uploading.remove(draft.id));
    }
  }

  Widget _voicePlayer(Map<String, dynamic> m, {required bool mine}) {
    final path = '${m['file_path']}';
    final length = (m['voice_ms'] as num).toInt();
    final bins = (m['voice_levels'] as List? ?? const [])
        .whereType<num>()
        .map((v) => v.toDouble())
        .toList();
    if (!voiceNotesSupported) return Text(T('voice_note_label'));
    final st = context.read<AppState>();
    return StreamBuilder<Duration>(
      stream: _player.player.positionStream,
      builder: (_, pos) => StreamBuilder(
        stream: _player.player.playerStateStream,
        builder: (_, playback) {
          final active = _player.key == path;
          return VoiceNotePlayer(
            duration: Duration(milliseconds: length),
            position: active ? (pos.data ?? Duration.zero) : Duration.zero,
            levels: bins,
            fillOnAccent: mine,
            playing:
                active &&
                playback.data?.playing == true &&
                playback.data?.processingState != ProcessingState.completed,
            onToggle: () async {
              try {
                await _player.toggle(
                  path,
                  () => st.api.signedUrl('chat', path),
                );
              } catch (_) {
                if (mounted)
                  toast(
                    context,
                    T('voice_note_play_failed'),
                    kind: ToastKind.error,
                  );
              }
            },
          );
        },
      ),
    );
  }

  String? _friendBanner;
  String _friendOther = '';
  bool _friendBusy = false;

  Future<void> _sendFriendRequest() async {
    final s = context.read<AppState>();
    setState(() => _friendBusy = true);
    try {
      final r = await s.api.friendRequest(_friendOther);
      if (!mounted) return;
      setState(() {
        _friendBusy = false;
        _friendBanner = null;
      });
      toast(
        context,
        r == 'sent' ? s.t('request_sent_ok') : s.t('requested'),
        kind: ToastKind.done,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _friendBusy = false);
      toast(context, s.err(e), kind: ToastKind.error);
    }
  }

  final List<Map<String, dynamic>> msgs = []; // oldest -> newest
  final input = TextEditingController();
  final inputFocus = FocusNode();
  Map<String, dynamic>? replyTo;
  final scroll = ScrollController();
  StreamSubscription? sub;
  bool loading = true, sending = false, more = true;
  String? typingName;
  RealtimeChannel? _typingCh;
  final Map<String, String> _typing = {};
  final Map<String, Timer> _typingTimers = {};
  int? _readUpTo; // أعلى رسالة وصلها باقي الأعضاء

  Future<void> _loadReads() async {
    try {
      final st = context.read<AppState>();
      final rows = await st.api.convMembers(cid);
      final myId = st.me!['id'];
      int? minOther;
      for (final r in rows) {
        if (r['user_id'] == myId) continue;
        final v = (r['last_read_id'] as num?)?.toInt() ?? 0;
        minOther = minOther == null ? v : (v < minOther ? v : minOther);
      }
      if (mounted) setState(() => _readUpTo = minOther);
    } catch (_) {}
  }

  Timer? typingTimer;
  DateTime _lastTyping = DateTime(2000);
  int get cid => widget.conv['id'];
  bool get isGroup => widget.conv['type'] == 'group';
  Map<String, dynamic>? _permission;
  int _permissionRequest = 0;
  bool get _readOnly =>
      isGroup &&
      _permission?['admins_only'] == true &&
      _permission?['my_role'] != 'admin';

  Future<void> _refreshPermission() async {
    if (!isGroup) return;
    final request = ++_permissionRequest;
    try {
      final val = await context.read<AppState>().api.groupPermissions(cid);
      if (!mounted || request != _permissionRequest) return;
      setState(() => _permission = val);
      if (_readOnly) inputFocus.unfocus();
    } catch (_) {}
  }

  Future<void> _openGroupInfo() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => GroupInfoV2(convId: cid)),
    );
    if (mounted) await _refreshPermission();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_loadVoiceDrafts(context.read<AppState>()));
    if (widget.draft != null && widget.draft!.trim().isNotEmpty)
      input.text = widget.draft!;
    final s = context.read<AppState>();
    // لو الاستحقاقات لسه ماوصلتش (فتح الشات من إشعار قبل ما التطبيق يجيبها)،
    // بنطلبها هنا، والكومبوزر بيتبني تاني أول ما توصل فالزر يظهر.
    if (s.ent == null) s.loadEntitlements();
    sub = s.events.stream.listen((e) {
      if (e['type'] == 'message' && e['message']['conv_id'] == cid) {
        final m = Map<String, dynamic>.from(e['message']);
        if (!msgs.any((x) => x['id'] == m['id'])) setState(() => msgs.add(m));
        s.api.markRead(cid).then((_) => _loadReads()).catchError((_) {});
        _loadReads();
      } else if (e['type'] == 'message_deleted' && e['conv_id'] == cid) {
        setState(() => msgs.removeWhere((x) => x['id'] == e['id']));
      } else if (e['type'] == 'reaction') {
        final i = msgs.indexWhere((x) => x['id'] == e['message_id']);
        if (i >= 0) {
          final m = Map<String, dynamic>.from(msgs[i]);
          final list = [
            for (final r in (m['message_reactions'] as List? ?? const []))
              Map<String, dynamic>.from(r as Map),
          ]..removeWhere((r) => '${r['user_id']}' == '${e['user_id']}');
          if (e['deleted'] != true && e['emoji'] != null) {
            list.add({'emoji': e['emoji'], 'user_id': e['user_id']});
          }
          m['message_reactions'] = list;
          m['rx'] = rxCounts(list);
          m['my_rx'] = rxMine(list, s.api.uid);
          setState(() => msgs[i] = m);
        }
      } else if (e['type'] == 'read' && e['conv_id'] == cid) {
        _loadReads();
      } else if (e['type'] == 'group_permissions' && e['conv_id'] == cid) {
        _refreshPermission();
      } else if (e['type'] == 'typing' && e['conv_id'] == cid) {
        setState(() => typingName = e['name']);
        typingTimer?.cancel();
        typingTimer = Timer(const Duration(seconds: 3), () {
          if (mounted) setState(() => typingName = null);
        });
      } else if (e['type'] == 'removed' && e['conv_id'] == cid && mounted) {
        Navigator.of(context).popUntil((r) => r.isFirst);
      }
    });
    scroll.addListener(() {
      if (scroll.position.pixels > scroll.position.maxScrollExtent - 200)
        loadOlder();
    });
    load();
    _subscribeTyping();
    _refreshPermission();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _voice.dispose();
    _player.dispose();
    input.dispose();
    inputFocus.dispose();
    sub?.cancel();
    typingTimer?.cancel();
    for (final t in _typingTimers.values) {
      t.cancel();
    }
    _typingCh?.unsubscribe();
    scroll.dispose();
    super.dispose();
  }

  Future<void> load() async {
    final s = context.read<AppState>();
    try {
      final r = await s.api.messages(cid);
      msgs
        ..clear()
        ..addAll(
          List<Map<String, dynamic>>.from(
            r
                .where((x) => '${x['event'] ?? ''}' != 'call')
                .map((x) => Map<String, dynamic>.from(x)),
          ),
        );
      more = r.length >= 40;
      s.api.markRead(cid).catchError((_) {});
      _loadReads();
    } catch (e) {
      if (mounted) toast(context, s.err(e), kind: ToastKind.error);
    }
    if (mounted) setState(() => loading = false);
  }

  Future<void> loadOlder() async {
    if (!more || msgs.isEmpty || loading) return;
    more = false;
    try {
      final r = await context.read<AppState>().api.messages(
        cid,
        before: (msgs.first['id'] as num?)?.toInt(),
      );
      if (r.isNotEmpty && mounted)
        setState(() {
          msgs.insertAll(
            0,
            List<Map<String, dynamic>>.from(
              r
                  .where((x) => '${x['event'] ?? ''}' != 'call')
                  .map((x) => Map<String, dynamic>.from(x)),
            ),
          );
          more = r.length >= 40;
        });
    } catch (_) {}
  }

  Future<void> send({XFile? image, XFile? file}) async {
    final s = context.read<AppState>();
    final text = input.text.trim();
    if (_readOnly || (text.isEmpty && image == null && file == null)) return;
    setState(() {
      sending = true;
      uploadProgress = 0;
    });
    try {
      if (isGroup) await s.api.checkGroupSend(cid);
      final m = await s.api.sendMessage(
        cid,
        text,
        image: image,
        file: file,
        replyTo: (replyTo?['id'] as num?)?.toInt(),
        onProgress: image == null ? null : (v) {
          if (mounted) setState(() => uploadProgress = v);
        },
      );
      input.clear();
      replyTo = null;
      // بعتنا خلاص: الفقاعة تتشال عند الطرف التاني على طول.
      _stopTyping();
      if (!msgs.any((x) => x['id'] == m['id']))
        msgs.add(Map<String, dynamic>.from(m));
      // القايمة توريّ آخر رسالة على طول من غير ما التطبيق يتقفل ويتفتح.
      s.refreshConvs();
    } catch (e) {
      final code = e is ApiError ? e.code : 'error';
      _refreshPermission();
      if (mounted) {
        if (code == 'friends_only') {
          // مش صاحب لسه: بانر جوه الشاشة بيفضل لحد ما يبعت الطلب أو يقفله
          setState(() {
            _friendBanner = s.t('friends_only');
            _friendOther = '${widget.conv['other_id'] ?? ''}';
          });
        } else {
          toast(context, s.err(e), kind: ToastKind.error);
        }
      }
    }
    if (mounted) setState(() => sending = false);
  }

  /// المشبك: شيت فيه صورتين — صورة من المعرض، أو ملف من الجهاز.
  Future<void> pick() async {
    final s = context.read<AppState>();
    final kind = await attachSheet(context);
    if (kind == null) return;
    if (kind == 'image') {
      final x = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1280,
        imageQuality: 80,
      );
      if (x != null) await send(image: x);
      return;
    }
    final r = await FilePicker.pickFiles();
    if (r.isEmpty) return;
    final pf = r.first;
    final f = pf.xFile;
    if (await f.length() > 20 * 1024 * 1024) {
      if (mounted) toast(context, s.t('file_big'), kind: ToastKind.error);
      return;
    }
    await send(file: f);
  }

  /// يبعت ستيكر: الرسالة بتشيل كود الستيكر بس، والسيرفر بيرفضها لو الخطة مش سامحة.
  Future<void> sendSticker(String code) async {
    final s = context.read<AppState>();
    try {
      if (_readOnly) return;
      if (isGroup) await s.api.checkGroupSend(cid);
      await s.api.sendSticker(widget.conv['id'] as int, code);
      await load();
    } catch (e) {
      if (mounted) toast(context, s.err(e), kind: ToastKind.error);
    }
  }

  void onType(String _) {
    if (DateTime.now().difference(_lastTyping).inMilliseconds > 1800) {
      _lastTyping = DateTime.now();
      _sendTypingPing();
    }
  }

  /// يقلب رياكشن المستخدم على الرسالة: نفس الإيموجي = شيل، غيره = بدّل.
  Future<void> _react(Map<String, dynamic> m, String emoji) async {
    final s = context.read<AppState>();
    final i = msgs.indexWhere((x) => x['id'] == m['id']);
    final was = i >= 0 ? msgs[i]['my_rx'] as String? : null;
    // تحديث فوري، والسيرفر بيأكد بعدها.
    if (i >= 0) {
      final mm = Map<String, dynamic>.from(msgs[i]);
      final list = [
        for (final r in (mm['message_reactions'] as List? ?? const []))
          Map<String, dynamic>.from(r as Map),
      ]..removeWhere((r) => '${r['user_id']}' == '${s.api.uid}');
      if (was != emoji) list.add({'emoji': emoji, 'user_id': s.api.uid});
      mm['message_reactions'] = list;
      mm['rx'] = rxCounts(list);
      mm['my_rx'] = was == emoji ? null : emoji;
      setState(() => msgs[i] = mm);
    }
    try {
      await s.api.toggleReaction((m['id'] as num).toInt(), emoji);
    } catch (e) {
      if (i >= 0 && mounted) {
        final mm = Map<String, dynamic>.from(msgs[i]);
        final list = [
          for (final r in (mm['message_reactions'] as List? ?? const []))
            Map<String, dynamic>.from(r as Map),
        ]..removeWhere((r) => '${r['user_id']}' == '${s.api.uid}');
        if (was != null) list.add({'emoji': was, 'user_id': s.api.uid});
        mm['message_reactions'] = list;
        mm['rx'] = rxCounts(list);
        mm['my_rx'] = was;
        setState(() => msgs[i] = mm);
      }
      if (mounted) toast(context, s.err(e), kind: ToastKind.error);
    }
  }

  Future<void> messageMenu(
    Map<String, dynamic> m,
    bool mine, [
    Rect? rect,
    bool showName = false,
  ]) async {
    final s = context.read<AppState>();
    final hasText = (m['text'] ?? '').toString().trim().isNotEmpty;
    final hasImg = m['image'] != null && m['deleted'] != true;
    final pick = rect != null
        ? await showMessageContextMenu(
            context,
            anchor: rect,
            mine: mine,
            hasText: hasText,
            hasImage: hasImg,
            bubble: Bubble(
              m: m,
              mine: mine,
              showName: showName,
              readUpTo: _readUpTo,
              onLong: () {},
            ),
          )
        : await showGlassSheet<String>(
            context: context,
            backgroundColor: Colors.transparent,
            builder: (_) => MessageActionsSheet(
              mine: mine,
              hasText: hasText,
              hasImage: hasImg,
              onPick: (v) => Navigator.pop(context, v),
            ),
          );
    if (pick == null || !mounted) return;

    if (pick.startsWith('react:')) {
      await _react(m, pick.substring(6));
      return;
    }
    if (pick == 'copy') {
      if (!hasText) return;
      await Clipboard.setData(ClipboardData(text: m['text']));
      if (mounted) toast(context, s.t('copied'));
      return;
    }
    if (pick == 'reply') {
      if (m['deleted'] == true) return;
      setState(() => replyTo = Map<String, dynamic>.from(m));
      inputFocus.requestFocus();
      return;
    }
    if (pick == 'forward') {
      if (m['deleted'] == true) return;
      await pickForwardTargets(context, m, exceptConv: cid);
      return;
    }
    if (pick == 'save') {
      if (!hasImg) return;
      try {
        final bytes = await s.api.sb.storage.from('chat').download(m['image']);
        if (!await Gal.hasAccess(toAlbum: true)) {
          if (!await Gal.requestAccess(toAlbum: true))
            throw Exception('no_access');
        }
        await Gal.putImageBytes(bytes, album: 'Daira');
        if (mounted) toast(context, s.t('image_saved'), kind: ToastKind.done);
      } catch (_) {
        if (mounted) toast(context, s.t('save_failed'));
      }
      return;
    }
    if (pick == 'hide') {
      try {
        await s.api.rpc('hide_message', {'p_id': m['id']});
        if (mounted)
          setState(() => msgs.removeWhere((x) => x['id'] == m['id']));
      } catch (_) {}
      return;
    }
    if (pick == 'delete') {
      // من غير تأكيد: الرسالة تختفي عندك فورًا، ومعاها توست «رجّع» ثانيتين.
      // الحذف عند الكل بيتبعت للسيرفر بعد الثانيتين لو مرجّعتش.
      final hidden = Map<String, dynamic>.from(m);
      var undone = false;
      setState(() {
        m['deleted'] = true;
        m['text'] = '';
        m['image'] = null;
      });
      showToast(
        context,
        s.t('deleted_msg'),
        actionLabel: s.t('undo'),
        onAction: () {
          undone = true;
          if (mounted)
            setState(() {
              m.addAll(hidden);
              m['deleted'] = hidden['deleted'] ?? false;
            });
        },
      );
      Future.delayed(kToastHold + const Duration(milliseconds: 250), () async {
        if (undone) return;
        try {
          await s.api.rpc('delete_message_for_all', {'p_id': hidden['id']});
        } catch (_) {
          if (mounted)
            setState(() {
              m.addAll(hidden);
              m['deleted'] = hidden['deleted'] ?? false;
            });
          if (mounted) toast(context, s.t('save_failed'));
        }
      });
      return;
    }
    if (pick == 'report') reportDialog(context, s, 'message', m['id']);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final myId = s.me!['id'];
    final c = widget.conv;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        titleSpacing: 0,
        title: InkWell(
          onTap: () => isGroup
              ? _openGroupInfo()
              : Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => UserProfileScreen(userId: c['other_id']),
                  ),
                ),
          child: Row(
            children: [
              Hero(
                tag: 'cv-${c['id']}',
                child: isGroup
                    ? GroupAvatar(
                        photo: c['photo'],
                        kind: c['kind'],
                        name: c['name'] ?? '',
                        size: 40,
                      )
                    : Avatar(photo: c['photo'], name: c['name'] ?? '', size: 40),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    nameWithBadge(
                      '${c['name'] ?? ''}',
                      kind: isGroup ? '' : '${c['verified_kind'] ?? ''}',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (isGroup)
                      Text(
                        '${c['members']} ${s.t('members')}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).hintColor,
                          fontWeight: FontWeight.normal,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          if (isGroup) ...[
            IconButton(
              tooltip: T('group_info_2'),
              onPressed: _openGroupInfo,
              icon: const Icon(Icons.info_outline_rounded, size: 22),
            ),
            IconButton(
              tooltip: T('daira_assistant'),
              onPressed: _readOnly ? null : () => openGroupAssistant(context),
              icon: Stack(
                clipBehavior: Clip.none,
                children: [
                  const Icon(Icons.auto_awesome_rounded, size: 22),
                  Positioned(
                    top: -2,
                    left: -3,
                    child: Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: kPaidGold,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
      body: ChatWallpaper(
        child: Column(
          children: [
            Expanded(
              child: loading
                  ? const Center(child: DairaLoader())
                  : ListView.builder(
                      controller: scroll,
                      reverse: true,
                      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                      itemCount: msgs.length + (typingName != null ? 1 : 0),
                      itemBuilder: (_, rawI) {
                        // فقاعة «بيكتب» بتقعد مكان أول رسالة جاية.
                        if (typingName != null && rawI == 0) {
                          return TypingBubble(
                            name: isGroup ? typingName : null,
                            dark:
                                Theme.of(context).brightness == Brightness.dark,
                          );
                        }
                        final i = rawI - (typingName != null ? 1 : 0);
                        final m = msgs[msgs.length - 1 - i];
                        final prev = i + 1 < msgs.length
                            ? msgs[msgs.length - 2 - i]
                            : null;
                        // رسايل النظام بتتكتب سطر في النص من غير فقاعة
                        final sys = chatSystemText(m);
                        if (sys != null) return ChatSysLine(text: sys);
                        final mine = m['sender_id'] == myId;
                        final showName =
                            isGroup &&
                            !mine &&
                            (prev == null ||
                                prev['sender_id'] != m['sender_id']);
                        // فاصل اليوم بيتحط فوق أول رسالة في اليوم
                        final when = DateTime.tryParse(
                          '${m['created_at'] ?? ''}',
                        )?.toLocal();
                        final prevWhen = prev == null
                            ? null
                            : DateTime.tryParse(
                                '${prev['created_at'] ?? ''}',
                              )?.toLocal();
                        final newDay =
                            when != null &&
                            (prevWhen == null || !chatSameDay(when, prevWhen));
                        Widget row = Bubble(
                          m: m,
                          voicePlayer:
                              m['voice_ms'] is num && m['file_path'] != null
                              ? _voicePlayer(m, mine: mine)
                              : null,
                          mine: mine,
                          showName: showName,
                          readUpTo: _readUpTo,
                          onReact: (e) => _react(m, e),
                          onLong: () => messageMenu(m, mine),
                          onLongRect: (r) => messageMenu(m, mine, r, showName),
                        );
                        // أفاتار صاحب الرسالة جنبها (في الفردي والجروبات)، والضغط
                        // عليه بيفتح بروفايله. رسايلي أنا من غير أفاتار زي واتساب.
                        // العرض ثابت ٢٨+٦ فالفقاعة مش بتتحرك ولا بتضيق على ٣٦٠px.
                        // الأفاتار في الجروبات بس؛ الشات الفردي من غير أفاتار.
                        if (isGroup)
                          row = ChatMsgRow(
                          mine: mine,
                          photo: m['sender_photo'],
                          name: '${m['sender_name'] ?? ''}',
                          senderId: m['sender_id'],
                          child: row,
                        );
                        if (!newDay) return row;
                        return Column(
                          children: [
                            ChatDayChip(when: when),
                            row,
                          ],
                        );
                      },
                    ),
            ),
            if (_friendBanner != null)
              InlineBanner(
                message: _friendBanner!,
                actionLabel: s.t('send_request'),
                busy: _friendBusy,
                onAction: _friendOther.isEmpty ? null : _sendFriendRequest,
                onClose: () => setState(() => _friendBanner = null),
              ),
            for (final draft in _drafts)
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 2,
                  ),
                  child: Card(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_uploading.contains(draft.id))
                          Padding(
                            padding: const EdgeInsets.all(10),
                            child: Text(T('voice_note_sending')),
                          )
                        else ...[
                          IconButton(
                            tooltip: T('cancel'),
                            onPressed: () async {
                              await removeVoiceDraft(draft);
                              if (mounted)
                                setState(() => _drafts.remove(draft));
                            },
                            icon: const Icon(Icons.close),
                          ),
                          Flexible(
                            child: TextButton.icon(
                              onPressed: _readOnly
                                  ? null
                                  : () => _sendVoice(draft),
                              icon: const Icon(Icons.refresh),
                              label: Text(T('voice_note_retry')),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            if (_readOnly)
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.lock_outline_rounded, size: 16),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          s.t('group_admins_only_notice'),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              ListenableBuilder(
                listenable: Listenable.merge([_voice, s]),
                builder: (_, __) => ChatComposer(
                  controller: input,
                  focus: inputFocus,
                  sending: sending,
                  progress: uploadProgress,
                  hint: s.t('type_msg'),
                  onPick: pick,
                  onSend: () => send(),
                  onStickers: (context.read<AppState>().ent?['sticker'] == true)
                      ? () => stickerSheet(context, sendSticker)
                      : null,
                  replyTo: replyTo,
                  onCancelReply: () => setState(() => replyTo = null),
                  voiceCapture: voiceNotesEnabled ? _voice : null,
                  startVoice: voiceNotesEnabled
                      ? () {
                          _holdingVoice = true;
                          unawaited(_startVoice());
                        }
                      : null,
                  endVoice: voiceNotesEnabled
                      ? () => unawaited(_finishVoice())
                      : null,
                  cancelVoice: voiceNotesEnabled
                      ? () => unawaited(_finishVoice(cancel: true))
                      : null,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// نص رسالة النظام: بترجع null لو الرسالة عادية.
String? chatSystemText(Map<String, dynamic> m) {
  if ('${m['event'] ?? ''}' != 'system') return null;
  final p = m['payload'];
  final code = p is Map ? '${p['sys'] ?? ''}' : '';
  final who = p is Map ? '${p['name'] ?? ''}'.trim() : '';
  switch (code) {
    case 'join':
      return who.isEmpty ? 'حد انضم للمحادثة' : '$who انضم للمحادثة';
    case 'leave':
      return who.isEmpty ? 'حد خرج من المحادثة' : '$who خرج من المحادثة';
    case 'create':
      return who.isEmpty ? 'تم إنشاء المحادثة' : '$who أنشأ المحادثة';
    case 'pin':
      return 'تم تثبيت رسالة';
    case 'unpin':
      return 'تم إلغاء تثبيت رسالة';
    case 'rename':
      return who.isEmpty ? 'تم تغيير اسم المحادثة' : 'غيّر $who اسم المحادثة';
    default:
      return null;
  }
}

bool chatSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// «اليوم» و«أمس» و«١٥ مارس» فوق أول رسالة في كل يوم
class ChatDayChip extends StatelessWidget {
  final DateTime? when;
  const ChatDayChip({super.key, required this.when});
  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    final now = DateTime.now();
    final d = when ?? now;
    final yesterday = now.subtract(const Duration(days: 1));
    final label = chatSameDay(d, now)
        ? s.t('chat_today')
        : chatSameDay(d, yesterday)
        ? s.t('chat_yesterday')
        : '${d.day} ${_monthAr(d.month)}';
    // في وضع الزجاج الفاصل بيبقى زجاج غامق شفاف بإطار فاتح، عشان النص يبان.
    final glass = gGlass.value;
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 10),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: glass
              ? Colors.black.withValues(alpha: 0.32)
              : Theme.of(context).cardTheme.color?.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(10),
          border: glass
              ? Border.all(
                  color: Colors.white.withValues(alpha: 0.10),
                  width: 1,
                )
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: glass
                ? Colors.white.withValues(alpha: 0.75)
                : Theme.of(context).hintColor,
          ),
        ),
      ),
    );
  }
}

String _monthAr(int m) => const [
  'يناير',
  'فبراير',
  'مارس',
  'أبريل',
  'مايو',
  'يونيو',
  'يوليو',
  'أغسطس',
  'سبتمبر',
  'أكتوبر',
  'نوفمبر',
  'ديسمبر',
][m - 1];

/// سطر رسالة نظام في نص الشات، من غير فقاعة
class ChatSysLine extends StatelessWidget {
  final String text;
  const ChatSysLine({super.key, required this.text});
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 24),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 11.5,
          color: Theme.of(context).hintColor,
          height: 1.4,
        ),
      ),
    ),
  );
}

/// شيت المرفقات: صورة من المعرض أو ملف من الجهاز. بيرجّع 'image' أو 'file'.
Future<String?> attachSheet(BuildContext context) {
  final s = context.read<AppState>();
  return showGlassSheet<String>(
    context: context,
    builder: (c) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 14, 12, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DairaSheetHead(
              icon: Icons.attach_file_rounded,
              title: s.t('attach'),
            ),
            DairaSheetRow(
              icon: Icons.image_rounded,
              label: s.t('image'),
              onTap: () => Navigator.pop(c, 'image'),
            ),
            DairaSheetRow(
              icon: Icons.insert_drive_file_rounded,
              label: s.t('file'),
              onTap: () => Navigator.pop(c, 'file'),
            ),
          ],
        ),
      ),
    ),
  );
}

/// شيت الستيكرات: الحزمة اللي على السيرفر، والصورة من جوه التطبيق.
Future<void> stickerSheet(
  BuildContext context,
  void Function(String code) onPick,
) async {
  final s = context.read<AppState>();
  final code = await showGlassSheet<String>(
    context: context,
    builder: (c) {
      final t = Theme.of(c);
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
              child: Row(
                children: [
                  Icon(
                    Icons.emoji_emotions_rounded,
                    size: 18,
                    color: accentOn(context),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    s.t('stickers'),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              height: 300,
              child: GridView.count(
                crossAxisCount: 4,
                padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
                mainAxisSpacing: 6,
                crossAxisSpacing: 6,
                children: [
                  for (var i = 1; i <= 26; i++)
                    InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => Navigator.pop(
                        c,
                        'bear_' + i.toString().padLeft(2, '0'),
                      ),
                      child: Container(
                        decoration: BoxDecoration(
                          color: t.colorScheme.surface.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.all(6),
                        child: Image.asset(
                          stickerAsset('bear_' + i.toString().padLeft(2, '0')),
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      );
    },
  );
  if (code != null) onPick(code);
}

/// شريط الكتابة في الشات: زر مرفقات، الحقل، وزر الإرسال
class ChatComposer extends StatelessWidget {
  final TextEditingController controller;
  final bool sending;
  final double progress;
  final String hint;
  final VoidCallback onPick;
  final VoidCallback onSend;
  final VoidCallback? onStickers;
  final Map<String, dynamic>? replyTo;
  final VoidCallback? onCancelReply;
  final FocusNode? focus;
  final VoiceCapture? voiceCapture;
  final VoidCallback? startVoice, endVoice, cancelVoice;
  const ChatComposer({
    super.key,
    required this.controller,
    required this.sending,
    this.progress = 0,
    required this.hint,
    required this.onPick,
    required this.onSend,
    this.onStickers,
    this.replyTo,
    this.onCancelReply,
    this.focus,
    this.voiceCapture,
    this.startVoice,
    this.endVoice,
    this.cancelVoice,
  });

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fieldBg = dark ? const Color(0xFF1F2330) : const Color(0xFFF1F3F7);
    final line = (dark ? Colors.white : Colors.black).withValues(alpha: 0.06);
    return Container(
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF14161F) : Colors.white,
        border: Border(top: BorderSide(color: line)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (replyTo != null) _ReplyBar(m: replyTo!, onCancel: onCancelReply),
          // شريط تقدم الرفع: بيبان بس وإحنا بنرفع صورة، عشان المستخدم يعرف وصل فين.
          if (sending && progress > 0 && progress < 1)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 0),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progress.clamp(0.0, 1.0),
                  minHeight: 3,
                  backgroundColor: Theme.of(context).dividerColor.withValues(alpha: .3),
                ),
              ),
            ),
          if (voiceCapture?.recording == true)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
              child: Column(
                children: [
                  VoiceRecordingStrip(
                    elapsed: voiceCapture!.elapsed,
                    levels: voiceCapture!.waveform,
                    onCancel: cancelVoice ?? () {},
                    onStop: endVoice,
                  ),
                  Text(
                    T(
                      voiceCapture!.cancelArmed
                          ? 'voice_note_release_cancel'
                          : 'voice_note_slide_cancel',
                    ),
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: fieldBg,
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      onPressed: sending ? null : onPick,
                      padding: EdgeInsets.zero,
                      icon: Icon(
                        Icons.attach_file_rounded,
                        size: 21,
                        color: Theme.of(context).hintColor,
                      ),
                    ),
                  ),
                  if (onStickers != null) ...[
                    const SizedBox(width: 6),
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: fieldBg,
                        shape: BoxShape.circle,
                      ),
                      child: IconButton(
                        onPressed: sending ? null : onStickers,
                        padding: EdgeInsets.zero,
                        icon: Icon(
                          Icons.emoji_emotions_outlined,
                          size: 21,
                          color: Theme.of(context).hintColor,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(width: 8),
                  Expanded(
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 44),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: fieldBg,
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: TextField(
                        controller: controller,
                        focusNode: focus,
                        minLines: 1,
                        maxLines: 4,
                        maxLength: 2000,
                        textInputAction: TextInputAction.newline,
                        style: const TextStyle(fontSize: 15, height: 1.4),
                        decoration: InputDecoration(
                          hintText: hint,
                          counterText: '',
                          filled: false,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: controller,
                    builder: (_, v, __) {
                      final has = v.text.trim().isNotEmpty;
                      if (!has && startVoice != null)
                        return GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onLongPressStart: sending
                              ? null
                              : (_) => startVoice!(),
                          onLongPressMoveUpdate: (d) => voiceCapture?.armCancel(
                            d.offsetFromOrigin.distance > 55,
                          ),
                          onLongPressEnd: (_) => endVoice?.call(),
                          onLongPressCancel: cancelVoice,
                          // من غير Tooltip: هو بيحطّ مستشعر ضغط مطوّل جواه وبيكسب الإيماءة
                          // فالمايك ما بيسجّلش خالص. الاسم للقارئ الشاشي في Semantics.
                          child: Semantics(
                            label: T('voice_note_hold'),
                            button: true,
                            child: Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: gGlass.value ? Colors.white : kSlateText,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.mic_rounded,
                                color: gGlass.value ? kFabInk : Colors.white,
                              ),
                            ),
                          ),
                        );
                      return PlaneSendButton(
                        size: 44,
                        iconSize: 20,
                        active: has,
                        inactiveColor: fieldBg,
                        onSend: (sending || !has) ? null : onSend,
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// الرسالة المقتبسة فوق مربع الكتابة.
class _ReplyBar extends StatelessWidget {
  final Map<String, dynamic> m;
  final VoidCallback? onCancel;
  const _ReplyBar({required this.m, this.onCancel});
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final hasImg = m['image'] != null;
    final txt = '${m['text'] ?? ''}'.trim();
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 0),
      child: Container(
        padding: const EdgeInsetsDirectional.fromSTEB(10, 6, 4, 6),
        decoration: BoxDecoration(
          color: t.colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(12),
        ),
        child: IntrinsicHeight(
          child: Row(
            children: [
              Container(
                width: 3,
                decoration: BoxDecoration(
                  color: accentOn(context),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${m['sender_name'] ?? ''}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: accentOn(context),
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                    Text(
                      txt.isEmpty && hasImg ? T('photo_msg') : txt,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, color: t.hintColor),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: onCancel,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(T('cancel'),
                    style: TextStyle(fontSize: 12.5, color: t.hintColor)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// الرسالة المقتبسة جوه الفقاعة.
class _QuoteBlock extends StatelessWidget {
  final String name, snip;
  final bool image, mine;
  final Color fg;
  const _QuoteBlock({
    required this.name,
    required this.snip,
    required this.image,
    required this.mine,
    required this.fg,
  });
  @override
  Widget build(BuildContext context) {
    final label = snip.trim().isEmpty && image ? T('photo_msg') : snip.trim();
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(8, 5, 8, 5),
      decoration: BoxDecoration(
        color: mine
            ? Colors.white.withValues(alpha: 0.16)
            : Colors.black.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(10),
      ),
      child: IntrinsicHeight(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 3,
              decoration: BoxDecoration(
                color: mine ? Colors.white : accentNow,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (name.isNotEmpty)
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: mine ? Colors.white : accentNow,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  Text(
                    label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: fg.withValues(alpha: 0.88),
                      fontSize: 13,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

List<MapEntry<String, int>> _rxList(Map<String, dynamic> m, String? uid) {
  final raw = m['rx'] is Map
      ? (m['rx'] as Map)
      : rxCounts(m['message_reactions']);
  final out = <MapEntry<String, int>>[
    for (final e in raw.entries) MapEntry('${e.key}', (e.value as num).toInt()),
  ];
  out.sort((a, b) => b.value.compareTo(a.value));
  return out;
}

/// صف الرسالة في الشات: أفاتار صاحب الرسالة جنبها (٢٨px + ٦ مسافة)، والضغط
/// عليه بيفتح بروفايله. رسايلي أنا من غير أفاتار زي واتساب. العرض ثابت فمفيش
/// تداخل ولا ضيق على ٣٦٠px.
class ChatMsgRow extends StatelessWidget {
  const ChatMsgRow({
    super.key,
    required this.mine,
    required this.child,
    this.photo,
    this.name,
    this.senderId,
  });

  final bool mine;
  final Widget child;
  final String? photo;
  final String? name;
  final Object? senderId;

  @override
  Widget build(BuildContext context) {
    if (mine) return child;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(end: 6, bottom: 4),
          child: FramedAvatar(
            photo: photo,
            name: name ?? '',
            size: 28,
            onTap: () => openUserProfile(context, senderId),
          ),
        ),
        Flexible(child: child),
      ],
    );
  }
}

class Bubble extends StatelessWidget {
  final Map<String, dynamic> m;
  final Widget? voicePlayer;
  final bool mine, showName;
  final int? readUpTo;
  final VoidCallback onLong;
  final ValueChanged<Rect>? onLongRect;

  /// تنزيل الملف من الرسالة. لو مش متمرر بيستخدم التنزيل الحقيقي.
  final Future<void> Function(Map<String, dynamic>)? onFileDownload;
  final void Function(String emoji)? onReact;
  const Bubble({
    super.key,
    required this.m,
    required this.mine,
    required this.showName,
    this.readUpTo,
    required this.onLong,
    this.onLongRect,
    this.onReact,
    this.onFileDownload,
    this.voicePlayer,
  });
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final _rx = _rxList(m, null).take(3).toList();
    final sticker = m['deleted'] == true ? '' : '${m['sticker'] ?? ''}';
    // الستيكر بيتعرض من غير فقاعة حواليه زي واتساب
    final bg = sticker.isNotEmpty
        ? Colors.transparent
        : (mine ? kPrimary : (dark ? const Color(0xFF1F2330) : Colors.white));
    // ignore: unused_element
    final fg = mine ? Colors.white : (dark ? Colors.white : Colors.black87);
    final text = (m['text'] ?? '') as String;
    final screenW = MediaQuery.of(context).size.width;
    final thumbW = (screenW * 0.55).clamp(140.0, 240.0);
    final hasImage = m['deleted'] != true && m['image'] != null;
    // كارت مشاركة بوست جوه الرسالة بدل اللينك الخام.
    final payload = m['payload'];
    final sharePostId = (payload is Map && payload['share'] == 'post')
        ? (payload['id'] as num?)?.toInt()
        : null;
    final pad = (hasImage || sticker.isNotEmpty)
        ? EdgeInsets.zero
        : const EdgeInsets.fromLTRB(10, 6, 10, 5);
    final cap = hasImage
        ? const EdgeInsets.fromLTRB(12, 8, 12, 0)
        : EdgeInsets.zero;
    final tpad = hasImage
        ? const EdgeInsets.fromLTRB(12, 2, 12, 8)
        : const EdgeInsets.fromLTRB(0, 2, 0, 0);
    return Align(
      alignment: mine
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: Builder(
        builder: (bctx) => GestureDetector(
          onLongPress: () {
            final rb = bctx.findRenderObject();
            if (onLongRect != null && rb is RenderBox && rb.hasSize) {
              onLongRect!(rb.localToGlobal(Offset.zero) & rb.size);
            } else {
              onLong();
            }
          },
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                margin: EdgeInsets.only(top: 3, bottom: _rx.isEmpty ? 3 : 26),
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.of(context).size.width * 0.72,
                ),
                padding: pad,
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadiusDirectional.only(
                    topStart: const Radius.circular(16),
                    topEnd: const Radius.circular(16),
                    bottomStart: Radius.circular(mine ? 16 : 4),
                    bottomEnd: Radius.circular(mine ? 4 : 16),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (showName)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          nameWithBadge(
                            m['sender_name'] ?? '',
                            kind: '${m['sender_verified'] ?? ''}',
                            style: TextStyle(
                              color: accentOn(context),
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                          PlanBadge(plan: '${m['sender_plan'] ?? ''}'),
                        ],
                      ),
                    if (m['reply_to'] != null && m['deleted'] != true)
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          hasImage ? 6 : 0,
                          hasImage ? 6 : 0,
                          hasImage ? 6 : 0,
                          6,
                        ),
                        child: _QuoteBlock(
                          name: '${m['reply_name'] ?? ''}',
                          snip: '${m['reply_snip'] ?? ''}',
                          image: m['reply_image'] == true,
                          mine: mine,
                          fg: fg,
                        ),
                      ),
                    // الصورة جوه الفقاعة زي واتساب: هامش صغير حوالينها، الكابشن تحتها،
                    // والوقت في الركن تحت جوه نفس الفقاعة. مفيش خط إطار.
                    if (sharePostId != null)
                      Padding(
                        padding: const EdgeInsets.all(6),
                        child: PostShareCard(postId: sharePostId, mine: mine),
                      ),
                    if (sticker.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.all(6),
                        child: SizedBox(
                          width: 128,
                          height: 128,
                          child: Image.asset(
                            stickerAsset(sticker),
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) =>
                                const SizedBox.shrink(),
                          ),
                        ),
                      ),
                    if (hasImage)
                      GestureDetector(
                        onTap: () => openImageViewer(context, '${m['image']}'),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: thumbW,
                            maxHeight: 260,
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadiusDirectional.only(
                              topStart: const Radius.circular(18),
                              topEnd: const Radius.circular(18),
                              bottomStart: Radius.zero,
                              bottomEnd: Radius.zero,
                            ),
                            child: SignedImage(
                              bucket: 'chat',
                              path: m['image'],
                              cacheWidth: 700,
                              fit: BoxFit.scaleDown,
                              fallback: SizedBox(
                                width: thumbW,
                                height: 140,
                                child: const Icon(Icons.image_rounded),
                              ),
                            ),
                          ),
                        ),
                      ),
                    if (voicePlayer != null && m['deleted'] != true)
                      SizedBox(width: 216, child: voicePlayer!)
                    else if (m['file_path'] != null && m['deleted'] != true)
                      Padding(
                        padding: cap,
                        child: FileBlock(
                          name: '${m['file_name'] ?? 'ملف'}',
                          bytes: m['file_size'] as num?,
                          mine: mine,
                          onDownload: () =>
                              (onFileDownload ??
                              (mm) => downloadChatFile(context, mm))(m),
                        ),
                      ),
                    if (text.isNotEmpty)
                      Padding(
                        padding: cap,
                        child: Text(
                          text,
                          style: TextStyle(
                            color: fg,
                            fontSize: 14.5,
                            height: 1.32,
                          ),
                        ),
                      ),
                    Padding(
                      padding: tpad,
                      child: Align(
                        alignment: AlignmentDirectional.centerEnd,
                        widthFactor: 1,
                        heightFactor: 1,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              fmtTime(m['created_at']),
                              style: TextStyle(
                                color: fg.withOpacity(0.6),
                                fontSize: 10,
                              ),
                            ),
                            // في فقاعة الصورة الوقت بس؛ علامات القراءة في المحادثات بس.
                            if (mine && !hasImage) ...[
                              const SizedBox(width: 4),
                              Icon(
                                ((m['id'] as num?)?.toInt() ?? 0) <=
                                        (readUpTo ?? -1)
                                    ? Icons.done_all_rounded
                                    : Icons.done_rounded,
                                size: 13,
                                color:
                                    ((m['id'] as num?)?.toInt() ?? 0) <=
                                        (readUpTo ?? -1)
                                    ? fg
                                    : fg.withOpacity(0.6),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (_rx.isNotEmpty)
                Positioned(
                  bottom: 3,
                  left: mine ? 6 : null,
                  right: mine ? null : 6,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final e in _rx)
                        Padding(
                          padding: const EdgeInsetsDirectional.only(end: 4),
                          child: RxChip(
                            emoji: e.key,
                            count: e.value,
                            mine: '${m['my_rx'] ?? ''}' == e.key,
                            onTap: () => onReact?.call(e.key),
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// بينزّل ملف الرسالة من التخزين ويفتح شيت المشاركة عشان المستخدم يحفظه في أي مكان.
Future<void> downloadChatFile(
  BuildContext context,
  Map<String, dynamic> m,
) async {
  final s = context.read<AppState>();
  final path = '${m['file_path'] ?? ''}';
  if (path.isEmpty) throw Exception('no_file');
  final url = await s.api.signedUrl('chat', path);
  if (url == null) throw Exception('no_url');
  final r = await http.get(Uri.parse(url));
  if (r.statusCode != 200) throw Exception('http_${r.statusCode}');
  final name = '${m['file_name'] ?? path.split('/').last}';
  final f = File('${Directory.systemTemp.path}/$name');
  await f.writeAsBytes(r.bodyBytes, flush: true);
  await SharePlus.instance.share(
    ShareParams(files: [XFile(f.path)], subject: name),
  );
}

const int kForwardMax = 5;

/// اختيار الشات (أو أكتر، لحد 5) وإعادة توجيه الرسالة ليهم. من غير علامة «محوّلة»، بتتبعت كرسالة عادية منه.
Future<void> pickForwardTargets(
  BuildContext context,
  Map<String, dynamic> m, {
  int? exceptConv,
}) async {
  final s = context.read<AppState>();
  final picked = await showGlassSheet<List<int>>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (ctx) => _ForwardSheet(
      convs: s.convs
          .where(
            (c) =>
                c['id'] != exceptConv &&
                !('${c['other_id'] ?? ''}' ==
                    'a11a50f0-0000-4000-8000-000000000001') &&
                !(c['type'] != 'group' && c['other_id'] == null),
          )
          .toList(),
    ),
  );
  if (picked == null || picked.isEmpty || !context.mounted) return;
  var ok = 0;
  for (final id in picked) {
    try {
      await s.api.forwardMessage(id, m);
      ok++;
    } catch (_) {}
  }
  if (!context.mounted) return;
  if (ok == picked.length) {
    toast(
      context,
      ok == 1 ? T('forwarded_one') : TP('forwarded_n', {'n': '$ok'}),
      kind: ToastKind.done,
    );
  } else {
    toast(context, T('forward_failed'), kind: ToastKind.error);
  }
  s.refreshConvs();
}

class _ForwardSheet extends StatefulWidget {
  final List<dynamic> convs;
  const _ForwardSheet({required this.convs});
  @override
  State<_ForwardSheet> createState() => _ForwardSheetState();
}

class _ForwardSheetState extends State<_ForwardSheet> {
  final sel = <int>[];
  final _q = TextEditingController();
  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final q = _q.text.trim();
    final list = widget.convs
        .where((c) => q.isEmpty || '${c['name'] ?? ''}'.contains(q))
        .toList();
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.7,
          child: Column(
            children: [
              const SizedBox(height: 14),
              Text(
                T('forward_to'),
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                child: TextField(
                  controller: _q,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: T('search_chats'),
                    prefixIcon: const Icon(Icons.search_rounded),
                    isDense: true,
                  ),
                ),
              ),
              Expanded(
                child: list.isEmpty
                    ? Center(
                        child: Text(
                          T('no_chats'),
                          style: TextStyle(color: t.hintColor),
                        ),
                      )
                    : ListView(
                        children: [
                          for (final c in list)
                            CheckboxListTile(
                              value: sel.contains((c['id'] as num).toInt()),
                              onChanged: (v) {
                                final id = (c['id'] as num).toInt();
                                setState(() {
                                  if (v == true) {
                                    if (sel.length < kForwardMax)
                                      sel.add(id);
                                    else
                                      toast(
                                        context,
                                        TP('forward_max', {
                                          'n': '$kForwardMax',
                                        }),
                                      );
                                  } else {
                                    sel.remove(id);
                                  }
                                });
                              },
                              secondary: c['type'] == 'group'
                                  ? GroupAvatar(
                                      photo: c['photo'],
                                      kind: c['kind'],
                                      name: '${c['name'] ?? ''}',
                                      size: 42,
                                    )
                                  : Avatar(
                                      photo: c['photo'],
                                      name: '${c['name'] ?? ''}',
                                      size: 42,
                                    ),
                              title: Text(
                                '${c['name'] ?? ''}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              controlAffinity: ListTileControlAffinity.leading,
                              tileColor: sel.contains((c['id'] as num).toInt())
                                  ? t.colorScheme.surfaceContainerHighest
                                        .withValues(alpha: 0.35)
                                  : null,
                              activeColor: accentNow,
                            ),
                        ],
                      ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: primaryButtonStyle(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: sel.isEmpty
                        ? null
                        : () => Navigator.pop(context, List<int>.from(sel)),
                    child: Text(
                      sel.isEmpty
                          ? T('forward_send')
                          : TP('forward_send_n', {'n': '${sel.length}'}),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// خلفية الشات: تدرّج هادي جداً + نقط خفيفة، بتتظبط مع الفاتح والغامق، وبتفضل تحت الفقاعات.
class ChatWallpaper extends StatelessWidget {
  final Widget child;

  /// خلفية المساعد: أساس تركواز غامق ورموز مذاكرة.
  final bool study;
  const ChatWallpaper({super.key, required this.child, this.study = false});
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Stack(
      children: [
        Positioned.fill(
          child: RepaintBoundary(
            child: CustomPaint(painter: _WallpaperPainter(dark, study)),
          ),
        ),
        Positioned.fill(child: child),
      ],
    );
  }
}

class _WallpaperPainter extends CustomPainter {
  final bool dark;
  final bool study;
  _WallpaperPainter(this.dark, this.study);

  // رموز البلاط: كورة، كاس، قلب، لمبة، ملعب، سماعة، رسالة، كتاب، تقويم. (x, y, زاوية) جوه بلاط 122x122.
  static const _tile = 122.0;
  static const _items = <(IconData, double, double, double)>[
    (Icons.sports_soccer_outlined, 18, 15, 0.0),
    (Icons.emoji_events_outlined, 55, 18, 0.25),
    (Icons.favorite_border_rounded, 97, 20, 0.2),
    (Icons.lightbulb_outline_rounded, 15, 55, -0.1),
    (Icons.stadium_outlined, 66, 57, 0.1),
    (Icons.headphones_outlined, 106, 53, 0.15),
    (Icons.chat_bubble_outline_rounded, 17, 98, -0.2),
    (Icons.menu_book_outlined, 58, 101, 0.15),
    (Icons.calendar_today_outlined, 102, 98, 0.0),
  ];

  static const _study = <(double, double, double)>[
    (20, 18, 0.1),
    (58, 18, 0.0),
    (95, 20, 0.0),
    (15, 56, 0.0),
    (56, 56, 0.0),
    (104, 56, 0.0),
    (20, 100, 0.1),
    (64, 98, 0.2),
    (98, 101, 0.1),
  ];

  @override
  void paint(Canvas c, Size s) {
    c.drawRect(
      Offset.zero & s,
      Paint()
        ..color = study
            ? (dark ? const Color(0xFF0E1920) : const Color(0xFFEAF2F1))
            : (dark ? const Color(0xFF0F131C) : const Color(0xFFF4F1EA)),
    );
    final col = study
        ? (dark ? const Color(0xFF5FE0C0) : const Color(0xFF0B6B58)).withValues(
            alpha: dark ? 0.10 : 0.10,
          )
        : (dark ? Colors.white : Colors.black).withValues(
            alpha: dark ? 0.065 : 0.07,
          );
    TextPainter ic(IconData d) => TextPainter(
      text: TextSpan(
        text: String.fromCharCode(d.codePoint),
        style: TextStyle(
          fontFamily: d.fontFamily,
          package: d.fontPackage,
          fontSize: 15,
          color: col,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    TextPainter tx0(String g) => TextPainter(
      text: TextSpan(
        text: g,
        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w300, color: col),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final items = study
        ? _study
        : [for (final it in _items) (it.$2, it.$3, it.$4)];
    final List<TextPainter?> painters = study
        ? [
            ic(Icons.menu_book_outlined),
            null,
            ic(Icons.circle_outlined),
            ic(Icons.lightbulb_outline_rounded),
            ic(Icons.auto_awesome_outlined),
            ic(Icons.science_outlined),
            null,
            ic(Icons.auto_awesome_outlined),
            ic(Icons.functions_rounded),
          ]
        : [for (final it in _items) ic(it.$1)];
    for (double ty = 0; ty < s.height; ty += _tile) {
      for (double tx = 0; tx < s.width; tx += _tile) {
        for (var i = 0; i < items.length; i++) {
          final it = items[i];
          final tp = painters[i];
          c.save();
          c.translate(tx + it.$1, ty + it.$2);
          c.rotate(it.$3);
          if (tp == null) {
            final line = Paint()
              ..color = col
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.4
              ..strokeCap = StrokeCap.round
              ..strokeJoin = StrokeJoin.round;
            final path = Path();
            if (i == 1) {
              // جذر تربيعي
              path
                ..moveTo(-7, 1)
                ..lineTo(-4, 1)
                ..lineTo(-1, 7)
                ..lineTo(4, -7)
                ..lineTo(8, -7);
            } else {
              // باي
              path
                ..moveTo(-7, -4)
                ..lineTo(7, -4)
                ..moveTo(-3, -4)
                ..lineTo(-4, 6)
                ..moveTo(3, -4)
                ..lineTo(3, 5)
                ..lineTo(5, 6);
            }
            c.drawPath(path, line);
          } else {
            tp.paint(c, Offset(-tp.width / 2, -tp.height / 2));
          }
          c.restore();
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _WallpaperPainter old) =>
      old.dark != dark || old.study != study;
}

/// مساعد دايرا جوه الجروب: مدفوع. السيرفر هو اللي بيقول مسموح ولا لأ، ولو مش مسموح بنعرض عرض هادي.
Future<void> openGroupAssistant(BuildContext c) async {
  final s = c.read<AppState>();
  var allowed = false;
  try {
    final r = await s.api.rpc('ai_group_gate');
    allowed = r is Map && r['allowed'] == true;
  } catch (_) {}
  if (!c.mounted) return;
  if (allowed) {
    Navigator.push(c, MaterialPageRoute(builder: (_) => const AiScreen()));
    return;
  }
  await showGlassSheet(
    context: c,
    opaque: true,
    builder: (ctx) {
      final t = Theme.of(ctx);
      return Container(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
        decoration: BoxDecoration(
          color: t.colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.auto_awesome_rounded, color: accentNow, size: 22),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    T('daira_assistant_groups'),
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: kPaidGold.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    T('paid'),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: kPaidGold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              T('group_assistant_help'),
              style: TextStyle(fontSize: 14, height: 1.6, color: t.hintColor),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: primaryButtonStyle(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: () => Navigator.pop(ctx),
                child: Text(
                  T('ok'),
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}
