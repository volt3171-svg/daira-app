import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:gal/gal.dart';
import 'package:share_plus/share_plus.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../api.dart';
import '../widgets.dart';
import 'message_actions.dart';
import 'message_context_menu.dart';
import 'image_viewer.dart';
import 'ai.dart';
import 'people.dart';
import 'groups.dart';
import 'group_info_v2.dart';
import 'group_info_v2.dart';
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
  void initState() { super.initState(); load(''); }
  Future<void> load(String q) async {
    try { final r = await context.read<AppState>().api.searchPeople(q); if (mounted) setState(() => users = r); } catch (_) {}
  }
  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    return Scaffold(
      appBar: AppBar(title: Text(s.t('new_chat'))),
      body: Column(children: [
        Padding(padding: const EdgeInsets.all(12), child: TextField(decoration: InputDecoration(hintText: s.t('search'), prefixIcon: const Icon(Icons.search)),
            onChanged: (q) { _t?.cancel(); _t = Timer(const Duration(milliseconds: 300), () => load(q)); })),
        Expanded(child: ListView.builder(itemCount: users.length, itemBuilder: (_, i) {
          final u = users[i];
          return ListTile(
            leading: Avatar(photo: u['photo'], name: u['name'], size: 46), title: Text(u['name'], style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text([u['city'], u['school']].where((x) => x != null && x != '').join(' · ')),
            onTap: () async {
              try {
                final c = await s.api.startDm('${u['id']}');
                if (!mounted) return;
                Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => ChatScreen(conv: {'id': c, 'other_id': u['id'], 'name': u['name'], 'photo': u['photo']})));
              } catch (e) { toast(context, s.err(e), kind: ToastKind.error); }
            });
        })),
      ]),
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

class _ChatScreenState extends State<ChatScreen> {
  String? _friendBanner;
  String _friendOther = '';
  bool _friendBusy = false;

  Future<void> _sendFriendRequest() async {
    final s = context.read<AppState>();
    setState(() => _friendBusy = true);
    try {
      final r = await s.api.friendRequest(_friendOther);
      if (!mounted) return;
      setState(() { _friendBusy = false; _friendBanner = null; });
      toast(context, r == 'sent' ? s.t('request_sent_ok') : s.t('requested'), kind: ToastKind.done);
    } catch (e) {
      if (!mounted) return;
      setState(() => _friendBusy = false);
      toast(context, s.err(e), kind: ToastKind.error);
    }
  }

  final List<Map<String, dynamic>> msgs = []; // oldest -> newest
  final input = TextEditingController();
  final scroll = ScrollController();
  StreamSubscription? sub;
  bool loading = true, sending = false, more = true;
  String? typingName;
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

  @override
  void initState() {
    super.initState();
    if (widget.draft != null && widget.draft!.trim().isNotEmpty) input.text = widget.draft!;
    final s = context.read<AppState>();
    sub = s.events.stream.listen((e) {
      if (e['type'] == 'message' && e['message']['conv_id'] == cid) {
        final m = Map<String, dynamic>.from(e['message']);
        if (!msgs.any((x) => x['id'] == m['id'])) setState(() => msgs.add(m));
        s.api.markRead(cid).then((_) => _loadReads()).catchError((_) {});
        _loadReads();
      } else if (e['type'] == 'message_deleted' && e['conv_id'] == cid) {
        setState(() => msgs.removeWhere((x) => x['id'] == e['id']));
      } else if (e['type'] == 'read' && e['conv_id'] == cid) {
        _loadReads();
      } else if (e['type'] == 'typing' && e['conv_id'] == cid) {
        setState(() => typingName = e['name']);
        typingTimer?.cancel();
        typingTimer = Timer(const Duration(seconds: 3), () { if (mounted) setState(() => typingName = null); });
      } else if (e['type'] == 'removed' && e['conv_id'] == cid && mounted) {
        Navigator.of(context).popUntil((r) => r.isFirst);
      }
    });
    scroll.addListener(() { if (scroll.position.pixels > scroll.position.maxScrollExtent - 200) loadOlder(); });
    load();
  }

  @override
  void dispose() { sub?.cancel(); typingTimer?.cancel(); scroll.dispose(); super.dispose(); }

  Future<void> load() async {
    final s = context.read<AppState>();
    try {
      final r = await s.api.messages(cid);
      msgs..clear()..addAll(List<Map<String, dynamic>>.from(r.map((x) => Map<String, dynamic>.from(x))));
      more = r.length >= 40;
      s.api.markRead(cid).catchError((_) {});
      _loadReads();
    } catch (e) { if (mounted) toast(context, s.err(e), kind: ToastKind.error); }
    if (mounted) setState(() => loading = false);
  }

  Future<void> loadOlder() async {
    if (!more || msgs.isEmpty || loading) return;
    more = false;
    try {
      final r = await context.read<AppState>().api.messages(cid, before: (msgs.first['id'] as num?)?.toInt());
      if (r.isNotEmpty && mounted) setState(() { msgs.insertAll(0, List<Map<String, dynamic>>.from(r.map((x) => Map<String, dynamic>.from(x)))); more = r.length >= 40; });
    } catch (_) {}
  }

  Future<void> send({XFile? image}) async {
    final s = context.read<AppState>();
    final text = input.text.trim();
    if (text.isEmpty && image == null) return;
    setState(() => sending = true);
    try {
      final m = await s.api.sendMessage(cid, text, image: image);
      input.clear();
      if (!msgs.any((x) => x['id'] == m['id'])) msgs.add(Map<String, dynamic>.from(m));
    } catch (e) {
      final code = e is ApiError ? e.code : 'error';
      if (mounted) {
        if (code == 'friends_only') {
          // مش صاحب لسه: بانر جوه الشاشة بيفضل لحد ما يبعت الطلب أو يقفله
          setState(() { _friendBanner = s.t('friends_only'); _friendOther = '${widget.conv['other_id'] ?? ''}'; });
        } else {
          toast(context, s.err(e), kind: ToastKind.error);
        }
      }
    }
    if (mounted) setState(() => sending = false);
  }

  Future<void> pick() async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1280, imageQuality: 80);
    if (x != null) await send(image: x);
  }

  void onType(String _) {
    if (DateTime.now().difference(_lastTyping).inSeconds > 2) { _lastTyping = DateTime.now(); context.read<AppState>().sendTyping(cid); }
  }

  Future<void> messageMenu(Map<String, dynamic> m, bool mine, [Rect? rect, bool showName = false]) async {
    final s = context.read<AppState>();
    final hasText = (m['text'] ?? '').toString().trim().isNotEmpty;
    final hasImg = m['image'] != null && m['deleted'] != true;
    final pick = rect != null
        ? await showMessageContextMenu(context, anchor: rect, mine: mine, hasText: hasText, hasImage: hasImg,
            bubble: Bubble(m: m, mine: mine, showName: showName, readUpTo: _readUpTo, onLong: () {}))
        : await showModalBottomSheet<String>(
            context: context,
            backgroundColor: Colors.transparent,
            builder: (_) => MessageActionsSheet(mine: mine, hasText: hasText, hasImage: hasImg, onPick: (v) => Navigator.pop(context, v)),
          );
    if (pick == null || !mounted) return;

    if (pick == 'copy') {
      if (!hasText) return;
      await Clipboard.setData(ClipboardData(text: m['text']));
      if (mounted) toast(context, s.t('copied'));
      return;
    }
    if (pick == 'share') {
      if (hasText) await Share.share(m['text']);
      return;
    }
    if (pick == 'save') {
      if (!hasImg) return;
      try {
        final bytes = await s.api.sb.storage.from('chat').download(m['image']);
        if (!await Gal.hasAccess(toAlbum: true)) {
          if (!await Gal.requestAccess(toAlbum: true)) throw Exception('no_access');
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
        if (mounted) setState(() => msgs.removeWhere((x) => x['id'] == m['id']));
      } catch (_) {}
      return;
    }
    if (pick == 'delete') {
      // من غير تأكيد: الرسالة تختفي عندك فورًا، ومعاها توست «رجّع» ثانيتين.
      // الحذف عند الكل بيتبعت للسيرفر بعد الثانيتين لو مرجّعتش.
      final hidden = Map<String, dynamic>.from(m);
      var undone = false;
      setState(() { m['deleted'] = true; m['text'] = ''; m['image'] = null; });
      showToast(context, s.t('deleted_msg'), actionLabel: s.t('undo'), onAction: () {
        undone = true;
        if (mounted) setState(() { m.addAll(hidden); m['deleted'] = hidden['deleted'] ?? false; });
      });
      Future.delayed(kToastHold + const Duration(milliseconds: 250), () async {
        if (undone) return;
        try {
          await s.api.rpc('delete_message_for_all', {'p_id': hidden['id']});
        } catch (_) {
          if (mounted) setState(() { m.addAll(hidden); m['deleted'] = hidden['deleted'] ?? false; });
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
              ? Navigator.push(context, MaterialPageRoute(builder: (_) => GroupInfoV2(convId: cid)))
              : Navigator.push(context, MaterialPageRoute(builder: (_) => UserProfileScreen(userId: c['other_id']))),
          child: Row(children: [
            isGroup ? GroupAvatar(photo: c['photo'], kind: c['kind'], name: c['name'] ?? '', size: 40) : Avatar(photo: c['photo'], name: c['name'] ?? '', size: 40),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(c['name'] ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
              if (typingName != null) Text(s.t('typing'), style: const TextStyle(fontSize: 12, color: kMint, fontWeight: FontWeight.normal))
              else if (isGroup) Text('${c['members']} ${s.t('members')}', style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor, fontWeight: FontWeight.normal)),
            ])),
          ]),
        ),
        actions: isGroup
            ? [
                IconButton(
                  tooltip: T('group_info_2'),
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => GroupInfoScreen(convId: (c['id'] as num).toInt()))),
                  icon: const Icon(Icons.info_outline_rounded, size: 22)),
                IconButton(
                  tooltip: T('daira_assistant'),
                  onPressed: () => openGroupAssistant(context),
                  icon: Stack(clipBehavior: Clip.none, children: [
                    const Icon(Icons.auto_awesome_rounded, size: 22),
                    Positioned(top: -2, left: -3, child: Container(width: 7, height: 7,
                        decoration: const BoxDecoration(color: kPaidGold, shape: BoxShape.circle))),
                  ]),
                ),
              ]
            : null,
      ),
      body: ChatWallpaper(child: Column(children: [
        Expanded(child: loading ? const Center(child: CircularProgressIndicator()) : ListView.builder(
          controller: scroll, reverse: true, padding: const EdgeInsets.fromLTRB(10, 8, 10, 8), itemCount: msgs.length,
          itemBuilder: (_, i) {
            final m = msgs[msgs.length - 1 - i];
            final mine = m['sender_id'] == myId;
            final prev = i + 1 < msgs.length ? msgs[msgs.length - 2 - i] : null;
            final showName = isGroup && !mine && (prev == null || prev['sender_id'] != m['sender_id']);
            return Bubble(m: m, mine: mine, showName: showName, readUpTo: _readUpTo, onLong: () => messageMenu(m, mine), onLongRect: (r) => messageMenu(m, mine, r, showName));
          })),
        if (_friendBanner != null)
          InlineBanner(
            message: _friendBanner!,
            actionLabel: s.t('send_request'),
            busy: _friendBusy,
            onAction: _friendOther.isEmpty ? null : _sendFriendRequest,
            onClose: () => setState(() => _friendBanner = null),
          ),
        ChatComposer(controller: input, sending: sending, hint: s.t('type_msg'), onPick: pick, onSend: () => send()),
      ])),
    );
  }
}

/// شريط الكتابة في الشات: زر مرفقات، الحقل، وزر الإرسال
class ChatComposer extends StatelessWidget {
  final TextEditingController controller;
  final bool sending;
  final String hint;
  final VoidCallback onPick;
  final VoidCallback onSend;
  const ChatComposer({super.key, required this.controller, required this.sending, required this.hint, required this.onPick, required this.onSend});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fieldBg = dark ? const Color(0xFF1F2330) : const Color(0xFFF1F3F7);
    final line = (dark ? Colors.white : Colors.black).withValues(alpha: 0.06);
    return Container(
      decoration: BoxDecoration(color: dark ? const Color(0xFF14161F) : Colors.white, border: Border(top: BorderSide(color: line))),
      child: SafeArea(top: false, child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(color: fieldBg, shape: BoxShape.circle),
            child: IconButton(
              onPressed: sending ? null : onPick,
              padding: EdgeInsets.zero,
              icon: Icon(Icons.attach_file_rounded, size: 21, color: Theme.of(context).hintColor),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            alignment: Alignment.center,
            decoration: BoxDecoration(color: fieldBg, borderRadius: BorderRadius.circular(22)),
            child: TextField(
              controller: controller,
              minLines: 1, maxLines: 4, maxLength: 2000,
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
                contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
            ),
          )),
          const SizedBox(width: 8),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (_, v, __) {
              final has = v.text.trim().isNotEmpty;
              return SizedBox(width: 44, height: 44, child: Material(
                color: has ? kPrimary : fieldBg,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: (sending || !has) ? null : onSend,
                  child: Icon(Icons.send_rounded, size: 20, textDirection: TextDirection.ltr, color: has ? kInk : Theme.of(context).hintColor),
                ),
              ));
            },
          ),
        ]),
      )),
    );
  }
}

class Bubble extends StatelessWidget {
  final Map<String, dynamic> m;
  final bool mine, showName;
  final int? readUpTo;
  final VoidCallback onLong;
  final ValueChanged<Rect>? onLongRect;
  const Bubble({super.key, required this.m, required this.mine, required this.showName, this.readUpTo, required this.onLong, this.onLongRect});
  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    final dark = Theme.of(context).brightness == Brightness.dark;
    final bg = mine ? kPrimary : (dark ? const Color(0xFF1F2330) : Colors.white);
    final fg = mine ? Colors.white : (dark ? Colors.white : Colors.black87);
    final text = (m['text'] ?? '') as String;
    final screenW = MediaQuery.of(context).size.width;
    final thumbW = (screenW * 0.55).clamp(140.0, 240.0);
    final hasImage = m['deleted'] != true && m['image'] != null;
    final pad = hasImage ? EdgeInsets.zero : const EdgeInsets.fromLTRB(12, 8, 12, 6);
    final cap = hasImage ? const EdgeInsets.fromLTRB(12, 8, 12, 0) : EdgeInsets.zero;
    final tpad = hasImage ? const EdgeInsets.fromLTRB(12, 2, 12, 8) : const EdgeInsets.fromLTRB(0, 2, 0, 0);
    return Align(
      alignment: mine ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
      child: Builder(builder: (bctx) => GestureDetector(
        onLongPress: () {
          final rb = bctx.findRenderObject();
          if (onLongRect != null && rb is RenderBox && rb.hasSize) {
            onLongRect!(rb.localToGlobal(Offset.zero) & rb.size);
          } else {
            onLong();
          }
        },
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 3), constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.76),
          padding: pad,
          decoration: BoxDecoration(color: bg, borderRadius: BorderRadiusDirectional.only(
              topStart: const Radius.circular(18), topEnd: const Radius.circular(18),
              bottomStart: Radius.circular(mine ? 18 : 4), bottomEnd: Radius.circular(mine ? 4 : 18))),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            if (showName) Text(m['sender_name'] ?? '', style: const TextStyle(color: kMint, fontWeight: FontWeight.w700, fontSize: 13)),
            // الصورة جوه الفقاعة زي واتساب: هامش صغير حوالينها، الكابشن تحتها،
            // والوقت في الركن تحت جوه نفس الفقاعة. مفيش خط إطار.
            if (hasImage) GestureDetector(
                onTap: () => openImageViewer(context, '${m['image']}'),
                child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: thumbW, maxHeight: 260),
                    child: ClipRRect(borderRadius: BorderRadiusDirectional.only(
                        topStart: const Radius.circular(18), topEnd: const Radius.circular(18),
                        bottomStart: Radius.zero, bottomEnd: Radius.zero),
                        child: SignedImage(bucket: 'chat', path: m['image'], cacheWidth: 700, fit: BoxFit.scaleDown,
                            fallback: SizedBox(width: thumbW, height: 140, child: const Icon(Icons.image_rounded)))))),
            if (text.isNotEmpty) Padding(padding: cap,
                child: Text(text, style: TextStyle(color: fg, fontSize: 16, height: 1.35))),
            Padding(padding: tpad,
                child: Align(alignment: AlignmentDirectional.centerEnd, widthFactor: 1, heightFactor: 1,
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text(fmtTime(m['created_at']), style: TextStyle(color: fg.withOpacity(0.6), fontSize: 11)),
                  // في فقاعة الصورة الوقت بس؛ علامات القراءة في المحادثات بس.
                  if (mine && !hasImage) ...[
                    const SizedBox(width: 4),
                    Icon(
                      ((m['id'] as num?)?.toInt() ?? 0) <= (readUpTo ?? -1) ? Icons.done_all_rounded : Icons.done_rounded,
                      size: 13,
                      color: ((m['id'] as num?)?.toInt() ?? 0) <= (readUpTo ?? -1) ? kInk : fg.withOpacity(0.6),
                    ),
                  ],
                ]))),
          ]),
        ),
      )),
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
    return Stack(children: [
      Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: _WallpaperPainter(dark, study)))),
      Positioned.fill(child: child),
    ]);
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
    (20, 18, 0.1), (58, 18, 0.0), (95, 20, 0.0),
    (15, 56, 0.0), (56, 56, 0.0), (104, 56, 0.0),
    (20, 100, 0.1), (64, 98, 0.2), (98, 101, 0.1),
  ];

  @override
  void paint(Canvas c, Size s) {
    c.drawRect(Offset.zero & s, Paint()..color = study ? (dark ? const Color(0xFF0E1920) : const Color(0xFFEAF2F1)) : (dark ? const Color(0xFF0F131C) : const Color(0xFFF4F1EA)));
    final col = study
        ? (dark ? const Color(0xFF5FE0C0) : const Color(0xFF0B6B58)).withValues(alpha: dark ? 0.10 : 0.10)
        : (dark ? Colors.white : Colors.black).withValues(alpha: dark ? 0.065 : 0.07);
    TextPainter ic(IconData d) => TextPainter(
          text: TextSpan(text: String.fromCharCode(d.codePoint), style: TextStyle(fontFamily: d.fontFamily, package: d.fontPackage, fontSize: 15, color: col)),
          textDirection: TextDirection.ltr)..layout();
    TextPainter tx0(String g) => TextPainter(
          text: TextSpan(text: g, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w300, color: col)),
          textDirection: TextDirection.ltr)..layout();
    final items = study ? _study : [for (final it in _items) (it.$2, it.$3, it.$4)];
    final List<TextPainter?> painters = study
        ? [ic(Icons.menu_book_outlined), null, ic(Icons.circle_outlined), ic(Icons.lightbulb_outline_rounded), ic(Icons.auto_awesome_outlined), ic(Icons.science_outlined), null, ic(Icons.auto_awesome_outlined), ic(Icons.functions_rounded)]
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
            final line = Paint()..color = col..style = PaintingStyle.stroke..strokeWidth = 1.4..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round;
            final path = Path();
            if (i == 1) {
              // جذر تربيعي
              path..moveTo(-7, 1)..lineTo(-4, 1)..lineTo(-1, 7)..lineTo(4, -7)..lineTo(8, -7);
            } else {
              // باي
              path..moveTo(-7, -4)..lineTo(7, -4)..moveTo(-3, -4)..lineTo(-4, 6)..moveTo(3, -4)..lineTo(3, 5)..lineTo(5, 6);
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
  bool shouldRepaint(covariant _WallpaperPainter old) => old.dark != dark || old.study != study;
}


/// مساعد دايرة جوه الجروب: مدفوع. السيرفر هو اللي بيقول مسموح ولا لأ، ولو مش مسموح بنعرض عرض هادي.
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
  await showModalBottomSheet(
    context: c,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      final t = Theme.of(ctx);
      return Container(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
        decoration: BoxDecoration(color: t.colorScheme.surface, borderRadius: const BorderRadius.vertical(top: Radius.circular(24))),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.auto_awesome_rounded, color: kMint, size: 22),
            const SizedBox(width: 8),
            Expanded(child: Text(T('daira_assistant_groups'), style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
            Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: kPaidGold.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(20)),
                child: Text(T('paid'), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: kPaidGold))),
          ]),
          const SizedBox(height: 12),
          Text(T('group_assistant_help'),
              style: TextStyle(fontSize: 14, height: 1.6, color: t.hintColor)),
          const SizedBox(height: 16),
          SizedBox(width: double.infinity, child: FilledButton(
            style: FilledButton.styleFrom(backgroundColor: kMint, foregroundColor: kInk, padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
            onPressed: () => Navigator.pop(ctx),
            child: Text(T('ok'), style: TextStyle(fontWeight: FontWeight.w800)),
          )),
        ]),
      );
    },
  );
}
