import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:livekit_client/livekit_client.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'api.dart';
import 'glass_theme.dart';
import 'call_notify.dart';
import 'main.dart' show navKey;
import 'widgets.dart';

/// مكالمة فردية صوت/فيديو: الحالة كلها في جدول calls، والصوت والفيديو على LiveKit.
/// المتكلم بيعمل صف بحالة ringing، والمستلم بيشوفه realtime (أو من إشعار FCM وهو مقفول).
class Calls {
  static final Calls i = Calls._();
  Calls._();

  SupabaseClient get _sb => Supabase.instance.client;

  /// المكالمة اللي بترن دلوقتي عليّا، لو فيه.
  Map<String, dynamic>? incoming;
  String? _myId;
  RealtimeChannel? _ch;
  Timer? _poll;
  final Set<String> _shown = {};

  String get _room =>
      'call-${DateTime.now().microsecondsSinceEpoch}-${Random().nextInt(1 << 20)}';

  Future<void> listen(String myId) async {
    if (_myId == myId && _ch != null) return;
    _myId = myId;
    await _ch?.unsubscribe();
    _ch = _sb.channel('calls-$myId')
      ..onPostgresChanges(
        event: PostgresChangeEvent.insert,
        schema: 'public',
        table: 'calls',
        filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'callee', value: myId),
        callback: (payload) => _onNew(payload.newRecord),
      )
      ..subscribe();
  }

  Future<void> stop() async {
    _poll?.cancel();
    _poll = null;
    await _ch?.unsubscribe();
    _ch = null;
    incoming = null;
    _myId = null;
  }

  void _onNew(Map<String, dynamic> row) {
    if ('${row['status'] ?? ''}' != 'ringing') return;
    final id = '${row['id']}';
    if (_shown.contains(id)) return;
    _shown.add(id);
    incoming = row;
    final nav = navKey.currentState;
    if (nav == null) return;
    nav.push(MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => IncomingCallScreen(call: row)));
  }

  /// المتكلم: بيعمل صف المكالمة ويفتح الشاشة.
  Future<String?> start({required int convId, required String peerId, required String kind}) async {
    try {
      final rows = await _sb.from('calls').insert({
        'conv_id': convId,
        'caller': _myId,
        'callee': peerId,
        'kind': kind,
        'room': _room,
        'status': 'ringing',
      }).select();
      final row = Map<String, dynamic>.from((rows as List).first as Map);
      final id = '${row['id']}';
      _shown.add(id);
      final nav = navKey.currentState;
      nav?.push(MaterialPageRoute(builder: (_) => CallScreen(call: row, outgoing: true)));
      return id;
    } catch (e) {
      return null;
    }
  }

  Future<bool> accept(String id) async {
    try {
      await _sb.from('calls').update({
        'status': 'accepted',
        'accepted_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('id', id);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> decline(String id) => _close(id, 'declined');

  Future<void> end(String id) => _close(id, 'ended');

  Future<void> _close(String id, String status) async {
    try {
      await _sb.from('calls').update({
        'status': status,
        'ended_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('id', id);
    } catch (_) {}
  }

  /// توكن LiveKit للمكالمة. السيرفر بيرفض لو مش طرف فيها أو خلصت.
  Future<Map<String, dynamic>> token(String id) async {
    try {
      final res = await _sb.functions.invoke('call-token', body: {'call': id});
      final d = res.data;
      if (d is Map) return Map<String, dynamic>.from(d);
      return {'error': 'bad_response'};
    } on FunctionException catch (e) {
      final d = e.details;
      if (d is Map && d['error'] != null) return {'error': '${d['error']}'};
      return {'error': 'server_error'};
    } catch (_) {
      return {'error': 'network'};
    }
  }
}

/// شاشة الرنين الواردة: زجاج، أفاتار، اسم، وزرارين.
class IncomingCallScreen extends StatefulWidget {
  final Map<String, dynamic> call;
  /// للمعاينة بس: اسم ثابت من غير ما يقرا من السيرفر.
  final String? previewName;
  const IncomingCallScreen({super.key, required this.call, this.previewName});
  @override
  State<IncomingCallScreen> createState() => _IncomingCallScreenState();
}

class _IncomingCallScreenState extends State<IncomingCallScreen> {
  String name = '';
  String? photo;
  bool busy = false;

  String get id => '${widget.call['id']}';
  bool get video => '${widget.call['kind']}' == 'video';

  @override
  void initState() {
    super.initState();
    cancelCallNotification();
    if (widget.previewName != null) {
      name = widget.previewName!;
    } else {
      _load();
    }
  }

  Future<void> _load() async {
    try {
      final row = await Supabase.instance.client
          .from('public_profiles')
          .select('name, photo')
          .eq('id', '${widget.call['caller']}')
          .maybeSingle();
      if (!mounted || row == null) return;
      setState(() {
        name = '${row['name'] ?? ''}';
        photo = row['photo'] as String?;
      });
    } catch (_) {}
  }

  Future<void> _answer() async {
    setState(() => busy = true);
    final ok = await Calls.i.accept(id);
    if (!mounted) return;
    if (!ok) {
      setState(() => busy = false);
      toast(context, 'مش قادر أرد دلوقتي');
      return;
    }
    Navigator.of(context).pushReplacement(MaterialPageRoute(
        builder: (_) => CallScreen(call: {...widget.call, 'status': 'accepted'}, outgoing: false)));
  }

  Future<void> _decline() async {
    await cancelCallNotification();
    await Calls.i.decline(id);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: dark ? const Color(0xFF0B1116) : const Color(0xFFE9EDF3),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const SizedBox(height: 8),
              Column(children: [
                Text(video ? 'مكالمة فيديو واردة' : 'مكالمة صوتية واردة',
                    style: TextStyle(fontSize: 15, color: Theme.of(context).hintColor)),
                const SizedBox(height: 22),
                Avatar(photo: photo, name: name, size: 132),
                const SizedBox(height: 18),
                Text(name, textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: onGlass(context))),
                const SizedBox(height: 8),
                Text('يتصل بيك…', style: TextStyle(fontSize: 14, color: Theme.of(context).hintColor)),
              ]),
              Padding(
                padding: const EdgeInsets.only(bottom: 26),
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                  _CallAction(
                    icon: Icons.call_end_rounded,
                    color: const Color(0xFFB4544F),
                    label: 'رفض',
                    onTap: busy ? null : _decline,
                  ),
                  _CallAction(
                    icon: video ? Icons.videocam_rounded : Icons.call_rounded,
                    color: const Color(0xFF219A4C),
                    label: 'رد',
                    onTap: busy ? null : _answer,
                  ),
                ]),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CallAction extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback? onTap;
  const _CallAction({required this.icon, required this.color, required this.label, this.onTap});
  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, children: [
        InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Container(
            width: 66,
            height: 66,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            child: Icon(icon, color: Colors.white, size: 28),
          ),
        ),
        const SizedBox(height: 8),
        Text(label, style: TextStyle(fontSize: 12.5, color: Theme.of(context).hintColor)),
      ]);
}

/// شاشة المكالمة الجارية: زجاج فوق خلفية غامقة، أفاتار واسم ووقت، وزرارات كتم/سبيكر/كاميرا/إنهاء.
class CallScreen extends StatefulWidget {
  final Map<String, dynamic> call;
  final bool outgoing;
  /// للمعاينة بس: بيعرض الحالة الجارية من غير ما يتصل بـ LiveKit.
  final bool preview;
  const CallScreen({super.key, required this.call, this.outgoing = false, this.preview = false});
  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen> {
  Room? room;
  String? error;
  bool connecting = true;
  bool muted = false;
  bool speaker = false;
  bool camOn = false;
  bool remoteJoined = false;
  int seconds = 0;
  Timer? _tick;
  Timer? _watch;
  String name = '';
  String? photo;

  String get id => '${widget.call['id']}';
  bool get video => '${widget.call['kind']}' == 'video';
  String get peer =>
      '${widget.outgoing ? widget.call['callee'] : widget.call['caller']}';

  @override
  void initState() {
    super.initState();
    cancelCallNotification();
    if (widget.preview) {
      name = 'ABDO AHMED';
      connecting = false;
      remoteJoined = true;
      seconds = 12;
    } else {
      _connect();
      _loadName();
    }
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && !connecting) setState(() => seconds++);
    });
    // لو الطرف التاني قفل من غير ما يرد، أو المكالمة خلصت، الشاشة تقفل.
    _watch = Timer.periodic(const Duration(seconds: 3), (_) => _checkState());
  }

  Future<void> _loadName() async {
    try {
      final row = await Supabase.instance.client
          .from('public_profiles')
          .select('name, photo')
          .eq('id', peer)
          .maybeSingle();
      if (!mounted || row == null) return;
      setState(() {
        name = '${row['name'] ?? ''}';
        photo = row['photo'] as String?;
      });
    } catch (_) {}
  }

  Future<void> _checkState() async {
    try {
      final row = await Supabase.instance.client
          .from('calls')
          .select('status')
          .eq('id', id)
          .maybeSingle();
      final st = '${row?['status'] ?? ''}';
      if (!mounted) return;
      if (st == 'declined' || st == 'ended' || st == 'missed') {
        await _leave(pop: true);
        return;
      }
      if (!widget.outgoing && st == 'accepted' && room == null) _connect();
    } catch (_) {}
  }

  Future<void> _connect() async {
    final tok = await Calls.i.token(id);
    if (!mounted) return;
    if (tok['token'] == null || tok['url'] == null) {
      setState(() {
        connecting = false;
        error = '${tok['error'] ?? 'connect_failed'}';
      });
      return;
    }
    try {
      final r = Room();
      r.addListener(_changed);
      await r.connect('${tok['url']}', '${tok['token']}');
      await r.localParticipant?.setMicrophoneEnabled(true);
      if (video) await r.localParticipant?.setCameraEnabled(true);
      if (!mounted) return;
      setState(() {
        room = r;
        connecting = false;
        camOn = video;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          connecting = false;
          error = 'connect_failed';
        });
      }
    }
  }

  void _changed() {
    final r = room;
    if (r == null || !mounted) return;
    final others = r.remoteParticipants.isNotEmpty;
    if (others != remoteJoined) setState(() => remoteJoined = others);
  }

  Future<void> _leave({bool pop = false}) async {
    _tick?.cancel();
    _watch?.cancel();
    final r = room;
    room = null;
    try {
      await r?.disconnect();
      await r?.dispose();
    } catch (_) {}
    if (pop && mounted) Navigator.of(context).maybePop();
  }

  Future<void> _hangup() async {
    await cancelCallNotification();
    await Calls.i.end(id);
    await _leave(pop: true);
  }

  String get _clock {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  void dispose() {
    _tick?.cancel();
    _watch?.cancel();
    room?.disconnect();
    super.dispose();
  }

  VideoTrack? get _remoteVideo {
    final r = room;
    if (r == null) return null;
    for (final p in r.remoteParticipants.values) {
      for (final pub in p.videoTrackPublications) {
        final t = pub.track;
        if (t is VideoTrack && !pub.muted) return t;
      }
    }
    return null;
  }

  VideoTrack? get _localVideo {
    final pubs = room?.localParticipant?.videoTrackPublications;
    if (pubs == null || pubs.isEmpty) return null;
    final t = pubs.first.track;
    return t is VideoTrack ? t : null;
  }

  Future<void> _flipCamera() async {
    final r = room;
    if (r == null) return;
    try {
      final devices = await Hardware.instance.enumerateDevices();
      final cams = devices.where((d) => d.kind == 'videoinput').toList();
      if (cams.length < 2) return;
      final cur = Hardware.instance.selectedVideoInput?.deviceId;
      final next = cams.firstWhere((d) => d.deviceId != cur, orElse: () => cams.first);
      await r.setVideoInputDevice(next);
    } catch (_) {}
  }

  /// للمعاينة بس: مكان الفيديو ببلوك واضح، لأن الفيديو الحقيقي محتاج مكالمة شغالة.
  Widget _previewStage(BuildContext context) => Stack(fit: StackFit.expand, children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: Container(
            color: const Color(0xFF22303B),
            alignment: Alignment.center,
            child: Text('فيديو الطرف التاني\n(بملء الشاشة)',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: Colors.white.withValues(alpha: 0.55))),
          ),
        ),
        PositionedDirectional(
          top: 12,
          start: 12,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Container(
              width: 96,
              height: 132,
              color: const Color(0xFF334155),
              alignment: Alignment.center,
              child: const Text('كاميرتك', style: TextStyle(fontSize: 11, color: Colors.white70)),
            ),
          ),
        ),
        PositionedDirectional(
          top: 12,
          end: 12,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(color: const Color(0x66000000), borderRadius: BorderRadius.circular(12)),
            child: Text(_clock, style: const TextStyle(fontSize: 12.5, color: Colors.white)),
          ),
        ),
      ]);

  Widget _videoStage(BuildContext context) {
    final remote = _remoteVideo;
    final local = _localVideo;
    if (widget.preview && video) return _previewStage(context);
    if (remote == null) {
      return Column(children: [
        Text(video ? 'مكالمة فيديو' : 'مكالمة صوتية',
            style: TextStyle(fontSize: 15, color: Theme.of(context).hintColor)),
        const SizedBox(height: 22),
        Avatar(photo: photo, name: name, size: 132),
        const SizedBox(height: 18),
        Text(name, textAlign: TextAlign.center,
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: onGlass(context))),
        const SizedBox(height: 8),
        Text(
          error != null
              ? 'المكالمة مش متاحة دلوقتي'
              : connecting
                  ? 'بيتصل…'
                  : remoteJoined
                      ? _clock
                      : 'مستني يرد…',
          style: TextStyle(fontSize: 14, color: Theme.of(context).hintColor),
        ),
      ]);
    }
    return Stack(fit: StackFit.expand, children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: VideoTrackRenderer(remote, fit: VideoViewFit.cover),
      ),
      PositionedDirectional(
        top: 12,
        start: 12,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            width: 96,
            height: 132,
            child: local != null
                ? VideoTrackRenderer(local, fit: VideoViewFit.cover, mirrorMode: VideoViewMirrorMode.mirror)
                : Container(color: const Color(0xFF334155), child: const Center(child: Icon(Icons.person, color: Colors.white54))),
          ),
        ),
      ),
      PositionedDirectional(
        top: 12,
        end: 12,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(color: const Color(0x66000000), borderRadius: BorderRadius.circular(12)),
          child: Text(_clock, style: const TextStyle(fontSize: 12.5, color: Colors.white)),
        ),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: dark ? const Color(0xFF0B1116) : const Color(0xFFE9EDF3),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const SizedBox(height: 8),
              Expanded(child: Column(children: [
                Text(video ? 'مكالمة فيديو' : 'مكالمة صوتية',
                    style: TextStyle(fontSize: 15, color: Theme.of(context).hintColor)),
                const SizedBox(height: 22),
                Expanded(child: _videoStage(context)),
              ])),
              Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                  _MiniAction(
                    icon: muted ? Icons.mic_off_rounded : Icons.mic_rounded,
                    on: muted,
                    label: muted ? 'مكتوم' : 'المايك',
                    onTap: () async {
                      final next = !muted;
                      await room?.localParticipant?.setMicrophoneEnabled(!next);
                      if (mounted) setState(() => muted = next);
                    },
                  ),
                  _MiniAction(
                    icon: speaker ? Icons.volume_up_rounded : Icons.volume_down_rounded,
                    on: speaker,
                    label: 'السماعة',
                    onTap: () async {
                      final next = !speaker;
                      try {
                        await room?.setSpeakerOn(next);
                      } catch (_) {}
                      if (mounted) setState(() => speaker = next);
                    },
                  ),
                  if (video)
                    _MiniAction(
                      icon: camOn ? Icons.videocam_rounded : Icons.videocam_off_rounded,
                      on: camOn,
                      label: 'الكاميرا',
                      onTap: () async {
                        final next = !camOn;
                        await room?.localParticipant?.setCameraEnabled(next);
                        if (mounted) setState(() => camOn = next);
                      },
                    ),
                  if (video)
                    _MiniAction(
                      icon: Icons.cameraswitch_rounded,
                      on: false,
                      label: 'تبديل',
                      onTap: _flipCamera,
                    ),
                  _CallAction(
                    icon: Icons.call_end_rounded,
                    color: const Color(0xFFB4544F),
                    label: 'إنهاء',
                    onTap: _hangup,
                  ),
                ]),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniAction extends StatelessWidget {
  final IconData icon;
  final bool on;
  final String label;
  final VoidCallback? onTap;
  const _MiniAction({required this.icon, required this.on, required this.label, this.onTap});
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: glassCircle(
          light: !dark,
          size: 54,
          child: Icon(icon, size: 22, color: on ? kPaidGold : onGlass(context)),
        ),
      ),
      const SizedBox(height: 8),
      Text(label, style: TextStyle(fontSize: 11.5, color: Theme.of(context).hintColor)),
    ]);
  }
}

/// كارد سجل المكالمة جوه الشات.
class CallLogCard extends StatelessWidget {
  final Map<String, dynamic> payload;
  final bool mine;
  const CallLogCard({super.key, required this.payload, required this.mine});
  @override
  Widget build(BuildContext context) {
    final kind = '${payload['kind'] ?? 'voice'}';
    final status = '${payload['status'] ?? ''}';
    final secs = (payload['seconds'] as num?)?.toInt() ?? 0;
    final missed = status == 'missed' || status == 'declined';
    final dur = '${arNum(secs ~/ 60)}:${arNum((secs % 60).toString().padLeft(2, '0'))}';
    final label = kind == 'video' ? 'مكالمة فيديو' : 'مكالمة صوتية';
    final sub = missed ? (mine ? 'فائتة' : 'مرفوضة') : dur;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Align(
      alignment: mine ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 3),
        padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 12, 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: dark ? const Color(0x1FFFFFFF) : const Color(0x14FFFFFF),
          border: Border.all(color: dark ? const Color(0x2EFFFFFF) : const Color(0x14000000), width: 1),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(missed ? Icons.call_missed_rounded : (kind == 'video' ? Icons.videocam_rounded : Icons.call_rounded),
              size: 18, color: missed ? const Color(0xFFB4544F) : const Color(0xFF37A86A)),
          const SizedBox(width: 8),
          Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: onGlass(context))),
            const SizedBox(height: 2),
            Text(sub, style: TextStyle(fontSize: 11.5, color: Theme.of(context).hintColor)),
          ]),
        ]),
      ),
    );
  }
}
