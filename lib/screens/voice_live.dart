import 'dart:async';
import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:livekit_client/livekit_client.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

import '../api.dart';
import '../bubble.dart';
import '../room_session.dart';
import '../widgets.dart';
import 'voice_sheets.dart';
import '../strings.dart';
import '../glass_theme.dart';

/// شخص في المكالمة: الاسم والصورة وهل بيتكلم وهل المايك مقفول.
class VoicePerson {
  final String name;
  final String? photo;
  final bool speaking;
  final bool muted;
  final bool me;
  /// مضيف الغرفة (بيظهر شيب ذهبي في التصميم).
  final bool host;
  /// رافع إيده.
  final bool raised;
  const VoicePerson({required this.name, this.photo, this.speaking = false, this.muted = false, this.me = false,
    this.host = false, this.raised = false});
}

/// شاشة المكالمة الصوتية لغرف المذاكرة.
/// الشكل في [VoiceRoomView] والمكالمة نفسها على LiveKit.
class VoiceLiveScreen extends StatefulWidget {
  const VoiceLiveScreen({super.key, required this.roomId, required this.title, this.subject = '', this.studied = Duration.zero});
  final int roomId;
  final String title;
  final String subject;
  final Duration studied;
  @override
  State<VoiceLiveScreen> createState() => _VoiceLiveScreenState();
}

class _VoiceLiveScreenState extends State<VoiceLiveScreen> {
  Room? room;
  bool connecting = true;
  bool muted = false;
  String? err;
  bool proOnly = false;
  EventsListener<RoomEvent>? _events;
  Timer? _poll;
  Map<String, dynamic> _detail = const {};
  List<Map<String, dynamic>> _notes = const [];
  final _chatUpdates = ValueNotifier<List<Map<String, dynamic>>>(const []);
  bool _chatOpen = false;
  int _lastSeen = 0;
  int _unread = 0;
  final List<_Float> _floats = [];

  @override
  void initState() {
    super.initState();
    RoomSession.screenOpen = true;
    if (RoomSession.matches(widget.roomId)) {
      // رجع من الأيقونة العايمة والمكالمة شغالة: بنكمل عليها بدل ما نعمل واحدة جديدة.
      final r = RoomSession.room!;
      room = r;
      muted = RoomSession.muted;
      connecting = false;
      _events = r.createListener()..on<DataReceivedEvent>(_onData);
      _loadDetail(first: true);
      _poll = Timer.periodic(const Duration(seconds: 6), (_) => _loadDetail());
    } else {
      _start();
    }
  }

  @override
  void dispose() {
    RoomSession.screenOpen = false;
    _poll?.cancel();
    _events?.dispose();
    // المكالمة بتكمل شغالة لو الشاشة اتقفلت، والقفل الحقيقي في _leave.
    _chatUpdates.dispose();
    super.dispose();
  }

  /// رسايل الغرفة والأعضاء والكود: من نفس دالة التفاصيل اللي شاشة الغرفة بتستخدمها.
  Future<void> _loadDetail({bool first = false}) async {
    final s = context.read<AppState>();
    try {
      final d = await s.api.studyRoomDetail(widget.roomId);
      Map<dynamic, Map<String, dynamic>> audio = {};
      if (_chatOpen) {
        try { audio = {for (final v in await s.api.studyRoomVoiceList(widget.roomId)) v['id']: v}; } catch (_) {}
      }
      if (!mounted) return;
      final notes = ((d['notes'] as List?) ?? const []).cast<Map>().map((e) {
        final m = Map<String, dynamic>.from(e);
        m['time'] = _hmt('${m['at'] ?? m['created_at'] ?? ''}');
        m['name'] = '${m['name'] ?? 'عضو'}';
        return {...m, ...?audio[m['id']]};
      }).toList().reversed.toList();
      final newest = notes.isEmpty ? 0 : (notes.last['id'] as num).toInt();
      setState(() {
        _detail = d;
        _notes = notes;
        if (_chatOpen) _chatUpdates.value = notes;
        if (first) { _lastSeen = newest; _unread = 0; }
        else if (newest > _lastSeen) { _unread += notes.where((n) => (n['id'] as num).toInt() > _lastSeen).length; }
      });
    } catch (_) {}
  }

  String _hmt(String iso) {
    final t = DateTime.tryParse(iso)?.toLocal();
    if (t == null) return '';
    final hh = t.hour.toString().padLeft(2, '0');
    final mm = t.minute.toString().padLeft(2, '0');
    return arNum('$hh:$mm');
  }

  List<Map<String, dynamic>> get _members {
    final list = ((_detail['members'] as List?) ?? const []).cast<Map>();
    return list.map((m) {
      final x = Map<String, dynamic>.from(m);
      return {'name': '${x['name'] ?? 'عضو'}', 'host': x['owner'] == true || x['is_owner'] == true};
    }).toList();
  }

  /// مفيش رجوع لجيتسي خالص: أي مشكلة بتظهر على شاشتنا وبزرار حاول تاني.
  Future<void> _start() async {
    final s = context.read<AppState>();
    if (mounted) setState(() { connecting = true; err = null; proOnly = false; });
    try {
      final cfg = await s.api.voiceConfig();
      if (cfg['live'] != true) {
        if (mounted) setState(() { connecting = false; err = s.t('voice_fail_off'); });
        return;
      }
    } catch (_) {
      if (mounted) setState(() { connecting = false; err = s.t('voice_fail'); });
      return;
    }

    final mic = await Permission.microphone.request();
    if (!mounted) return;
    if (!mic.isGranted) {
      setState(() { connecting = false; err = s.t('voice_mic_denied'); });
      return;
    }

    final tok = await s.api.voiceToken(widget.roomId);
    if (!mounted) return;
    final e = '${tok['error'] ?? ''}';
    if (e == 'plan_required') {
      setState(() { connecting = false; proOnly = true; });
      return;
    }
    if (e == 'not_member') {
      setState(() { connecting = false; err = s.t('voice_fail_member'); });
      return;
    }
    if (e == 'voice_off' || e == 'voice_not_configured') {
      setState(() { connecting = false; err = s.t('voice_fail_off'); });
      return;
    }
    if (e.isNotEmpty || tok['token'] == null || tok['url'] == null) {
      setState(() { connecting = false; err = s.t('voice_fail'); });
      return;
    }

    try {
      final r = Room();
      r.addListener(_changed);
      await r.connect('${tok['url']}', '${tok['token']}');
      await r.localParticipant?.setMicrophoneEnabled(true);
      if (!mounted) return;
      _events = r.createListener()..on<DataReceivedEvent>(_onData);
      RoomSession.keep(r, widget.roomId, widget.title);
      setState(() { room = r; connecting = false; });
      await _loadDetail(first: true);
      _poll = Timer.periodic(const Duration(seconds: 6), (_) => _loadDetail());
    } catch (ex) {
      if (!mounted) return;
      setState(() { connecting = false; err = s.err(ex); });
    }
  }

  void _changed() { if (mounted) setState(() {}); }

  void _onData(DataReceivedEvent e) {
    try {
      final m = jsonDecode(utf8.decode(e.data));
      if (m is Map && m['t'] == 'react' && m['e'] != null) _float('${m['e']}');
    } catch (_) {}
  }

  Future<void> _react(String emoji) async {
    _float(emoji);
    try {
      await room?.localParticipant?.publishData(utf8.encode(jsonEncode({'t': 'react', 'e': emoji, 'n': _myName})),
        reliable: false, topic: 'react');
    } catch (_) {}
  }

  String get _myName {
    final me = context.read<AppState>().me;
    return '${me?['name'] ?? ''}';
  }

  /// إيموجي بيطلع لفوق ويختفي، لكل اللي في الغرفة.
  void _float(String emoji) {
    if (!mounted) return;
    final f = _Float(emoji, DateTime.now().millisecondsSinceEpoch);
    setState(() => _floats.add(f));
    Timer(const Duration(milliseconds: 1800), () {
      if (mounted) setState(() => _floats.removeWhere((x) => x.id == f.id));
    });
  }

  Future<void> _sendNote(String body) async {
    final s = context.read<AppState>();
    try {
      await s.api.studyRoomNoteAdd(widget.roomId, body);
      await _loadDetail();
      if (mounted) setState(() { _lastSeen = _notes.isEmpty ? 0 : (_notes.last['id'] as num).toInt(); _unread = 0; });
    } catch (_) {}
  }

  void _sheet(Widget child) {
    showGlassSheet(context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
      useSafeArea: false,
      builder: (c) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(c).bottom),
        child: child,
      ));
  }

  Future<void> _openChat() async {
    if (_chatOpen) return;
    setState(() { _unread = 0; _lastSeen = _notes.isEmpty ? 0 : (_notes.last['id'] as num).toInt(); });
    _chatOpen = true;
    _chatUpdates.value = _notes;
    unawaited(_loadDetail());
    try {
      await showGlassSheet<void>(context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
        builder: (context) => Padding(padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
          child: ValueListenableBuilder(valueListenable: _chatUpdates, builder: (_, notes, __) => VoiceChatSheet(
            notes: notes, roomId: widget.roomId, onSend: _sendNote,
            canRecord: () => RoomSession.matches(widget.roomId) && RoomSession.muted,
            onVoiceSent: () { if (mounted) unawaited(_loadDetail()); },
          )),
        ));
    } finally {
      _chatOpen = false;
    }
  }

  void _openReact() => _sheet(VoiceReactionsSheet(onPick: (e) { Navigator.maybePop(context); _react(e); }));

  void _openInvite() {
    final code = '${_detail['invite_code'] ?? ''}'.trim();
    _sheet(VoiceInviteSheet(code: code, members: _members,
      onCopy: () { Clipboard.setData(ClipboardData(text: code)); toast(context, T('v_code_copied')); },
      onShare: () { Clipboard.setData(ClipboardData(text: code)); toast(context, T('v_code_clip')); }));
  }

  void _openMenu() {
    final code = '${_detail['invite_code'] ?? ''}'.trim();
    _sheet(VoiceMenuSheet(
      name: widget.title, subject: widget.subject,
      members: _members.length, minutes: widget.studied.inMinutes,
      code: code,
      onCopy: () { Clipboard.setData(ClipboardData(text: code)); toast(context, T('v_code_copied')); },
      onLeave: () { Navigator.maybePop(context); _leave(); },
      onBubble: () { Navigator.maybePop(context); _toggleBubble(); },
    ));
  }

  Future<void> _toggleBubble() async {
    if (RoomBubble.showing) { await RoomBubble.hide(); if (mounted) toast(context, T('v_bubble_off')); return; }
    if (!await RoomBubble.canDraw()) {
      if (!mounted) return;
      toast(context, T('v_bubble_perm'));
      await RoomBubble.requestPermission();
      return;
    }
    await RoomBubble.show(widget.roomId, widget.title);
    if (mounted) toast(context, T('v_bubble_on'));
  }

  Future<void> _toggleMute() async {
    final r = room;
    if (r == null) return;
    final on = !muted;
    await r.localParticipant?.setMicrophoneEnabled(!on);
    RoomSession.muted = on;
    if (mounted) setState(() => muted = on);
  }

  Future<void> _leave() async {
    _events?.dispose();
    _events = null;
    await RoomSession.leave();
    if (mounted) Navigator.of(context).pop();
  }

  List<VoicePerson> get _people {
    final r = room;
    final live = <String, RemoteParticipant>{};
    r?.remoteParticipants.forEach((k, p) => live[p.identity] = p);
    final me = r?.localParticipant;
    final out = <VoicePerson>[];
    final members = ((_detail['members'] as List?) ?? const []).cast<Map>();
    if (members.isNotEmpty) {
      for (final m in members) {
        final x = Map<String, dynamic>.from(m);
        final id = '${x['id'] ?? ''}';
        final mine = x['me'] == true || (me != null && id == me.identity);
        final p = live[id];
        out.add(VoicePerson(
          name: '${x['name'] ?? ''}'.isEmpty ? T('v_member') : '${x['name']}',
          photo: '${x['photo'] ?? ''}'.isEmpty ? null : '${x['photo']}',
          me: mine,
          host: x['host'] == true,
          speaking: mine ? (me?.isSpeaking ?? false) : (p?.isSpeaking ?? false),
          muted: mine ? muted : (p == null ? false : p.audioTrackPublications.every((t) => t.muted)),
        ));
      }
      return out;
    }
    if (me != null) {
      out.add(VoicePerson(name: '${me.name}'.isEmpty ? T('v_me') : '${me.name}', speaking: me.isSpeaking, muted: muted, me: true));
    }
    for (final p in r?.remoteParticipants.values ?? const <RemoteParticipant>[]) {
      out.add(VoicePerson(name: p.name.isEmpty ? T('v_member') : p.name, speaking: p.isSpeaking,
        muted: p.audioTrackPublications.every((t) => t.muted)));
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    if (proOnly) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.title, maxLines: 1, overflow: TextOverflow.ellipsis)),
        body: Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.mic_off_rounded, size: 40, color: accentOn(context)),
          const SizedBox(height: 14),
          Text(s.t('voice_pro_only'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Text(s.t('voice_pro_hint'), textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: Theme.of(context).hintColor)),
          const SizedBox(height: 16),
          FilledButton(onPressed: () => Navigator.of(context).pop(), child: Text(s.t('ok'))),
        ]))),
      );
    }
    if (err != null) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.title, maxLines: 1, overflow: TextOverflow.ellipsis)),
        body: Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(err!, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          FilledButton(onPressed: _start, child: Text(s.t('retry'))),
        ]))),
      );
    }
    return Scaffold(
      body: Stack(children: [
        SafeArea(child: VoiceRoomView(
          name: widget.title,
          subject: widget.subject,
          studied: widget.studied,
          people: _people,
          connecting: connecting,
          muted: muted,
          chatUnread: _unread,
          pinned: _notes.isEmpty ? '' : '${_notes.last['body'] ?? ''}',
          pinnedBy: _notes.isEmpty ? '' : '${_notes.last['name'] ?? ''}',
          onMute: _toggleMute,
          onLeave: _leave,
          onChat: _openChat,
          onReact: _openReact,
          onAdd: _openInvite,
          onMenu: _openMenu,
        )),
        for (final f in _floats) _FloatingEmoji(key: ValueKey(f.id), emoji: f.emoji),
      ]),
    );
  }
}


/// شكل غرفة الصوت حسب تصميمه: المنصة فوق، والمستمعين شبكة، وشريط تحكم تحت.
// ===== شكل الغرفة: مطابق لتصميمه (CSS في ملف التصميم) =====
const _vBg = Color(0xFF0F131C);
const _vInk = Color(0xFFF5EFDF);
const _vDim = Color(0xFFC4C9D4);
const _vGreen = Color(0xFF64748B);
const _vRed = Color(0xFFD32F2F);
const _vGold = Color(0xFFE9B04A);
const _avBg = [Color(0xFF1D2B45), Color(0xFF173A3D), Color(0xFF3D2230), Color(0xFF2C2547), Color(0xFF17372F), Color(0xFF3B3220)];
const _avFg = [Color(0xFF9DBCF5), Color(0xFF86DBE0), Color(0xFFF0A1C0), Color(0xFFBBA9F2), Color(0xFF7FE0BD), Color(0xFFF0C36B)];
const _arDigits = '٠١٢٣٤٥٦٧٨٩';

/// أرقام عربية-هندية زي تصميمه.
String _num(int v) => v.toString().split('').map((c) => _arDigits[c.codeUnitAt(0) - 48]).join();

/// خلفية زجاجية بنفس قيم التصميم: تعبئة 12%→5%، حدود 34% فوق و12% حوالين، ظل 0 8 24، بلور 20.
class _Glass extends StatelessWidget {
  const _Glass({required this.child, required this.radius, this.padding = EdgeInsets.zero, this.width, this.height, this.shadow});
  final Widget child;
  final double radius;
  final EdgeInsets padding;
  final double? width;
  final double? height;
  final List<BoxShadow>? shadow;
  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    return Container(
      width: width, height: height,
      decoration: BoxDecoration(borderRadius: r,
        boxShadow: shadow ?? const [BoxShadow(color: Color(0x14000000), blurRadius: 80, offset: Offset(0, 12)),
          BoxShadow(color: Color(0x0D000000), blurRadius: 180, offset: Offset(0, 24)),
          BoxShadow(color: Color(0x08000000), blurRadius: 300, offset: Offset(0, 36)),
          BoxShadow(color: Color(0x05000000), blurRadius: 460, offset: Offset(0, 52))]),
      child: ClipRRect(borderRadius: r, child: Stack(fit: StackFit.passthrough, children: [
        Positioned.fill(child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 20, sigmaY: 20), child: const SizedBox.expand())),
        Container(padding: padding, decoration: const BoxDecoration(gradient: LinearGradient(
          begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x1FFFFFFF), Color(0x0DFFFFFF)])), child: child),
        Positioned.fill(child: IgnorePointer(child: _Sheen(radius: radius))),
      ])),
    );
  }
}

/// لمعة ناعمة فوق الزجاج بدل خط أبيض حاد: تدرّج بينزل لصفر من غير أي حرف.
class _Sheen extends StatelessWidget {
  const _Sheen({required this.radius});
  final double radius;
  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    return Stack(children: [
      Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(borderRadius: r,
        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
          colors: const [Color(0x1AFFFFFF), Color(0x08FFFFFF), Color(0x00FFFFFF)],
          stops: const [0.0, 0.18, 0.42])))),
      Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(borderRadius: r,
        border: Border.all(color: const Color(0x14FFFFFF), width: 1)))),
    ]);
  }
}

/// دواير الضوء في الخلفية: 240/280/300 بكسل وبلور 60.
class _Glow extends StatelessWidget {
  const _Glow({required this.size, required this.color, required this.opacity});
  final double size;
  final Color color;
  final double opacity;
  @override
  Widget build(BuildContext context) {
    return IgnorePointer(child: ImageFiltered(
      imageFilter: ui.ImageFilter.blur(sigmaX: 60, sigmaY: 60),
      child: Container(width: size, height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, color: color.withValues(alpha: opacity))),
    ));
  }
}

class VoiceRoomView extends StatefulWidget {
  const VoiceRoomView({super.key, required this.name, this.subject = '', this.studied = Duration.zero,
    this.people = const [], this.connecting = false, this.muted = false, this.onMute, this.onLeave,
    this.onAdd, this.onChat, this.onReact, this.onMenu, this.chatUnread = 0, this.pinned = '', this.pinnedBy = ''});
  final String name;
  final String subject;
  final Duration studied;
  final List<VoicePerson> people;
  final bool connecting;
  final bool muted;
  final VoidCallback? onMute;
  final VoidCallback? onLeave;
  final VoidCallback? onAdd;
  final VoidCallback? onChat;
  final VoidCallback? onReact;
  final VoidCallback? onMenu;
  final int chatUnread;
  /// آخر سؤال مثبت في الغرفة، لو فيه.
  final String pinned;
  final String pinnedBy;
  @override
  State<VoiceRoomView> createState() => _VoiceRoomViewState();
}

class _VoiceRoomViewState extends State<VoiceRoomView> {
  Timer? _t;
  late Duration _studied = widget.studied;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 1), (_) { if (mounted) setState(() => _studied += const Duration(seconds: 1)); });
  }

  @override
  void dispose() { _t?.cancel(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final onStage = widget.people.take(2).toList();
    final listeners = widget.people.skip(2).toList();
    final mins = _studied.inMinutes;
    return Directionality(textDirection: TextDirection.rtl, child: ColoredBox(color: _vBg, child: Stack(children: [
      const Positioned(left: -90, top: -40, child: _Glow(size: 240, color: Color(0xFFD99A32), opacity: 0.30)),
      const Positioned(right: -110, top: 190, child: _Glow(size: 280, color: Color(0xFF12A57A), opacity: 0.42)),
      const Positioned(left: -110, top: 560, child: _Glow(size: 300, color: Color(0xFF1A8F86), opacity: 0.38)),
      Positioned(left: 0, right: 0, top: 0, bottom: 116 + MediaQuery.paddingOf(context).bottom,
        child: SafeArea(bottom: false, child: LayoutBuilder(builder: (c, cons) {
        // على 844 مسافاته زي ما هي. على شاشة أقصر بنلم المسافات وبعدين حشو الكارت،
        // عشان سؤال المثبت والشريط السفلي ما يدخلوش في بعض.
        // المحتوى بيقف فوق الشريط السفلي دايمًا، فمهما كان طول الشاشة مش ممكن يدخل فيه.
        final tight = cons.maxHeight < 700;
        final g1 = tight ? 16.0 : 24.0, g2 = 22.0, g3 = 28.0;
        final stagePad = tight ? 12.0 : 24.0;
        final gridGap = tight ? 10.0 : 14.0;
        final avSize = tight ? 56.0 : 62.0;
        return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(height: 60, child: Row(children: [
            _RoundButton(icon: Icons.keyboard_arrow_down_rounded, size: 44, iconSize: 22, onTap: () => Navigator.maybePop(context)),
            const SizedBox(width: 12),
            Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(widget.name, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.right,
                style: const TextStyle(fontFamily: kHeadFont, fontSize: 18, fontWeight: FontWeight.w700, height: 1.3, letterSpacing: 0, color: _vInk)),
              const SizedBox(height: 2),
              Row(mainAxisAlignment: MainAxisAlignment.start, children: [
                Container(width: 8, height: 8, decoration: const BoxDecoration(color: _vGreen, shape: BoxShape.circle)),
                const SizedBox(width: 6),
                Flexible(child: Text('${T('v_live')} · ${_num(widget.people.length)} ${widget.people.length == 1 ? T('v_person') : T('v_people')} · ${_num(mins)} ${T('v_minutes')}',
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontFamily: kAppFont, fontSize: 12, letterSpacing: 0, color: _vDim))),
              ]),
            ])),
            const SizedBox(width: 12),
            _RoundButton(icon: Icons.more_horiz_rounded, size: 44, iconSize: 22, onTap: widget.onMenu ?? widget.onReact),
          ])),
          if (widget.connecting) const Padding(padding: EdgeInsets.symmetric(vertical: 80), child: Center(child: DairaLoader()))
          else ...[
            SizedBox(height: g1),
            _Label(T('v_on_stage')),
            const SizedBox(height: 8),
            if (onStage.isNotEmpty)
              _Glass(radius: 28, padding: EdgeInsets.symmetric(vertical: stagePad, horizontal: 20),
                child: Row(spacing: 12, children: [for (var i = 0; i < onStage.length; i++) Expanded(child: _StageTile(p: onStage[i], pal: i == 0 ? 4 : 5))])),
            if (listeners.isNotEmpty) ...[
              SizedBox(height: g2),
              _Label('${T('v_listeners')} · ${_num(listeners.length)}'),
              const SizedBox(height: 12),
              _Listeners(list: listeners, runGap: gridGap, avSize: avSize),
            ],
            if (widget.pinned.isNotEmpty) ...[
              SizedBox(height: g3),
              GestureDetector(onTap: widget.onChat, child: _PinnedBar(text: widget.pinned, by: widget.pinnedBy)),
            ],
          ],
        ]),
      ); }))),
      Positioned(left: 20, right: 20, bottom: 24 + MediaQuery.paddingOf(context).bottom, height: 80, child: _ControlBar(
        muted: widget.muted, chatUnread: widget.chatUnread,
        onMute: widget.onMute, onChat: widget.onChat, onReact: widget.onReact, onAdd: widget.onAdd, onLeave: widget.onLeave)),
    ])));
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Text(text, textAlign: TextAlign.right,
    style: const TextStyle(fontFamily: kHeadFont, fontSize: 13, fontWeight: FontWeight.w600, letterSpacing: 0, color: _vDim));
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.icon, required this.size, required this.iconSize, this.onTap});
  final IconData icon;
  final double size;
  final double iconSize;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => GestureDetector(onTap: onTap, child: _Glass(radius: size / 2, width: size, height: size,
    child: Center(child: Icon(icon, size: iconSize, color: Colors.white, textDirection: TextDirection.ltr))));
}

class _Wave extends StatelessWidget {
  const _Wave();
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
    for (var i = 0; i < 5; i++) Container(width: 3, height: 16, margin: const EdgeInsets.symmetric(horizontal: 1.5),
      decoration: BoxDecoration(color: _vGreen, borderRadius: BorderRadius.circular(2))),
  ]);
}

class _StageTile extends StatelessWidget {
  const _StageTile({required this.p, required this.pal});
  final VoicePerson p;
  final int pal;
  @override
  Widget build(BuildContext context) {
    final ring = p.speaking ? _vGreen : const Color(0x29FFFFFF);
    final faceBg = p.me ? const Color(0xFF3B3220) : const Color(0xFF17372F);
    final faceFg = p.me ? const Color(0xFFF0C36B) : const Color(0xFF7FE0BD);
    final badgeBg = p.muted ? const Color(0xFF1B2230) : _vGreen;
    final badgeFg = p.muted ? const Color(0xFFFF9A9A) : const Color(0xFF06231A);
    return Column(mainAxisSize: MainAxisSize.min, children: [
      SizedBox(width: 104, height: 104, child: Stack(clipBehavior: Clip.none, children: [
        Container(decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: ring, width: 3),
          boxShadow: p.speaking ? [BoxShadow(color: _vGreen.withValues(alpha: 0.35), blurRadius: 16)] : null)),
        Center(child: Container(width: 90, height: 90, alignment: Alignment.center,
          decoration: BoxDecoration(shape: BoxShape.circle, color: faceBg),
          child: p.photo != null
            ? ClipOval(child: SignedImage(bucket: 'avatars', path: p.photo!, width: 90, height: 90, cacheWidth: 270,
                fallback: Text(p.name.isEmpty ? '؟' : String.fromCharCode(p.name.runes.first),
                  style: TextStyle(fontFamily: kAppFont, fontSize: 38, fontWeight: FontWeight.w700, letterSpacing: 0, color: faceFg))))
            : p.me
              ? const Icon(Icons.person_outline_rounded, size: 40, color: Color(0xFFF0C36B))
              : Text(p.name.isEmpty ? '؟' : String.fromCharCode(p.name.runes.first),
                  style: TextStyle(fontFamily: kAppFont, fontSize: 38, fontWeight: FontWeight.w700, letterSpacing: 0, color: faceFg)))),
        Positioned(left: -2, bottom: -2, child: Container(width: 30, height: 30, alignment: Alignment.center,
          decoration: BoxDecoration(shape: BoxShape.circle, color: badgeBg, border: Border.all(color: const Color(0xFF17232A), width: 2)),
          child: Icon(p.muted ? Icons.mic_off_rounded : Icons.mic_rounded, size: 16, color: badgeFg, textDirection: TextDirection.ltr))),
      ])),
      const SizedBox(height: 8),
      Text(p.me ? T('v_you') : p.name, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center,
        style: const TextStyle(fontFamily: kAppFont, fontSize: 16, fontWeight: FontWeight.w700, height: 1.3, letterSpacing: 0, color: _vInk)),
      const SizedBox(height: 8),
      Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(12),
          color: p.host ? const Color(0x29E9B04A) : const Color(0x1AFFFFFF)),
        child: Text(p.host ? T('v_host') : T('v_speaker'), style: TextStyle(fontFamily: kAppFont, fontSize: 11, fontWeight: FontWeight.w600,
          letterSpacing: 0, color: p.host ? const Color(0xFFF0C36B) : const Color(0xFFE6E9EF)))),
      const SizedBox(height: 8),
      SizedBox(height: 18, child: Center(child: p.muted
        ? Text(T('v_muted'), style: TextStyle(fontFamily: kAppFont, fontSize: 12, letterSpacing: 0, color: Color(0xFFFF9A9A)))
        : const _Wave())),
    ]);
  }
}

class _Listeners extends StatelessWidget {
  const _Listeners({required this.list, this.runGap = 14, this.avSize = 62});
  final List<VoicePerson> list;
  final double runGap;
  final double avSize;
  @override
  Widget build(BuildContext context) {
    final cap = list.length > 8 ? 7 : 8;
    final shown = list.take(cap).toList();
    final extra = list.length - shown.length;
    return LayoutBuilder(builder: (c, cons) {
      final w = (cons.maxWidth - 3 * 12) / 4;
      return Wrap(spacing: 12, runSpacing: runGap, children: [
        for (var i = 0; i < shown.length; i++) SizedBox(width: w, child: _ListenerItem(p: shown[i], pal: i, size: avSize)),
        if (extra > 0) SizedBox(width: w, child: Column(mainAxisSize: MainAxisSize.min, children: [
          _Glass(radius: avSize / 2, width: avSize, height: avSize, child: Center(child: Text('+${_num(extra)}',
            style: TextStyle(fontFamily: kAppFont, fontSize: avSize < 60 ? 15 : 17, fontWeight: FontWeight.w700, letterSpacing: 0, color: _vInk)))),
          const SizedBox(height: 6),
          Text(T('v_others'), maxLines: 1, style: TextStyle(fontFamily: kAppFont, fontSize: 12, letterSpacing: 0, color: Color(0xFFD4D8E0))),
        ])),
      ]);
    });
  }
}

class _ListenerItem extends StatelessWidget {
  const _ListenerItem({required this.p, required this.pal, this.size = 62});
  final VoicePerson p;
  final int pal;
  final double size;
  @override
  Widget build(BuildContext context) {
    final i = pal % 6;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      SizedBox(width: size, height: size, child: Stack(clipBehavior: Clip.none, children: [
        Container(width: size, height: size, alignment: Alignment.center,
          decoration: BoxDecoration(shape: BoxShape.circle, color: _avBg[i], border: Border.all(color: const Color(0x24FFFFFF))),
          child: p.photo != null
            ? ClipOval(child: SignedImage(bucket: 'avatars', path: p.photo!, width: size, height: size, cacheWidth: (size * 3).toInt()))
            : Text(p.name.isEmpty ? '؟' : String.fromCharCode(p.name.runes.first),
                style: TextStyle(fontFamily: kAppFont, fontSize: size * 0.39, fontWeight: FontWeight.w600, letterSpacing: 0, color: _avFg[i]))),
        if (p.raised) Positioned(top: -4, left: -4, child: Container(width: 24, height: 24, alignment: Alignment.center,
          decoration: BoxDecoration(shape: BoxShape.circle, color: _vGold, border: Border.all(color: const Color(0xFF17232A), width: 2)),
          child: const Icon(Icons.front_hand_rounded, size: 13, color: Color(0xFF2A1D05), textDirection: TextDirection.ltr))),
      ])),
      const SizedBox(height: 6),
      Text(p.me ? T('v_you') : p.name, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center,
        style: const TextStyle(fontFamily: kAppFont, fontSize: 12, letterSpacing: 0, color: Color(0xFFD4D8E0))),
    ]);
  }
}

class _PinnedBar extends StatelessWidget {
  const _PinnedBar({required this.text, required this.by});
  final String text;
  final String by;
  @override
  Widget build(BuildContext context) {
    var body = text;
    if (by.isNotEmpty && body.startsWith('$by:')) body = body.substring(by.length + 1).trim();
    return _Glass(radius: 26, height: 52, padding: const EdgeInsets.fromLTRB(16, 0, 12, 0), child: Row(children: [
      Container(width: 28, height: 28, alignment: Alignment.center,
        decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFF1D2B45)),
        child: Text(by.isEmpty ? '؟' : String.fromCharCode(by.runes.first),
          style: const TextStyle(fontFamily: kAppFont, fontSize: 13, fontWeight: FontWeight.w600, letterSpacing: 0, color: Color(0xFF9DBCF5)))),
      const SizedBox(width: 10),
      Expanded(child: Text.rich(maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.right, TextSpan(children: [
        if (by.isNotEmpty) TextSpan(text: '$by ', style: const TextStyle(fontFamily: kAppFont, fontSize: 13, fontWeight: FontWeight.w600, letterSpacing: 0, color: Colors.white)),
        TextSpan(text: body, style: const TextStyle(fontFamily: kAppFont, fontSize: 13, letterSpacing: 0, color: Color(0xFFE6E9EF))),
      ]))),
      const SizedBox(width: 10),
      const Icon(Icons.chevron_left_rounded, size: 18, color: _vDim, textDirection: TextDirection.ltr),
    ]));
  }
}

class _ControlBar extends StatelessWidget {
  const _ControlBar({required this.muted, required this.chatUnread, this.onMute, this.onChat, this.onReact, this.onAdd, this.onLeave});
  final bool muted;
  final int chatUnread;
  final VoidCallback? onMute;
  final VoidCallback? onChat;
  final VoidCallback? onReact;
  final VoidCallback? onAdd;
  final VoidCallback? onLeave;
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (c, cons) {
    // مسافة واضحة بين كل زرار والتاني، ولو الشاشة ضيقة بنقص كل زرار شوية بدل ما يلزقوا في بعض.
    const pad = 12.0, minGap = 8.0;
    final inner = cons.maxWidth - pad * 2;
    var mic = 60.0, small = 56.0;
    final free = inner - (mic + small * 4);
    if (free < minGap * 4) {
      final cut = (minGap * 4 - free) / 5;
      mic -= cut; small -= cut;
    }
    return _Glass(radius: 40, height: 80, padding: const EdgeInsets.symmetric(horizontal: pad),
      shadow: const [BoxShadow(color: Color(0x1A000000), blurRadius: 100, offset: Offset(0, 16)),
          BoxShadow(color: Color(0x10000000), blurRadius: 220, offset: Offset(0, 32)),
          BoxShadow(color: Color(0x09000000), blurRadius: 340, offset: Offset(0, 48)),
          BoxShadow(color: Color(0x05000000), blurRadius: 500, offset: Offset(0, 64))],
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        GestureDetector(onTap: onMute, child: Container(width: mic, height: mic, alignment: Alignment.center,
          decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: const Color(0x33FFFFFF)),
            color: muted ? const Color(0x1AFFFFFF) : null,
            gradient: muted ? null : const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
              colors: [Color(0xFFE9EDF3), Color(0xFFCBD5E1)])),
          child: Icon(muted ? Icons.mic_off_rounded : Icons.mic_rounded, size: mic < 56 ? 24 : 26,
            color: muted ? const Color(0xFFFF9A9A) : const Color(0xFF04241B), textDirection: TextDirection.ltr))),
        _BarButton(icon: Icons.chat_bubble_outline_rounded, onTap: onChat, badge: chatUnread, size: small),
        _BarButton(icon: Icons.emoji_emotions_outlined, onTap: onReact, size: small),
        _BarButton(icon: Icons.person_add_alt_1_rounded, onTap: onAdd, size: small),
        GestureDetector(onTap: onLeave, child: Container(width: small, height: small, alignment: Alignment.center,
          decoration: BoxDecoration(shape: BoxShape.circle, color: _vRed, border: Border.all(color: const Color(0x40FFFFFF)),
            boxShadow: const [BoxShadow(color: Color(0x26D32F2F), blurRadius: 50, offset: Offset(0, 12)),
              BoxShadow(color: Color(0x14D32F2F), blurRadius: 140, offset: Offset(0, 24)),
              BoxShadow(color: Color(0x0AD32F2F), blurRadius: 260, offset: Offset(0, 38))]),
          child: Icon(Icons.logout_rounded, size: small < 54 ? 22 : 24, color: Colors.white, textDirection: TextDirection.ltr))),
      ]));
    });
  }
}

class _BarButton extends StatelessWidget {
  const _BarButton({required this.icon, this.onTap, this.badge = 0, this.size = 56});
  final IconData icon;
  final VoidCallback? onTap;
  final int badge;
  final double size;
  @override
  Widget build(BuildContext context) {
    return SizedBox(width: size, height: size, child: Stack(clipBehavior: Clip.none, children: [
      GestureDetector(onTap: onTap, child: Container(width: size, height: size, alignment: Alignment.center,
        decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0x1AFFFFFF), border: Border.all(color: const Color(0x29FFFFFF))),
        child: Icon(icon, size: size < 54 ? 22 : 24, color: Colors.white, textDirection: TextDirection.ltr))),
      if (badge > 0) Positioned(top: -4, right: -2, child: Container(height: 20, constraints: const BoxConstraints(minWidth: 20),
        padding: const EdgeInsets.symmetric(horizontal: 5), alignment: Alignment.center,
        decoration: BoxDecoration(color: _vRed, borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xFF1B2A2A), width: 2)),
        child: Text(_num(badge), style: const TextStyle(fontFamily: kAppFont, fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 0, color: Colors.white)))),
    ]));
  }
}

/// إيموجي عايم بيطلع لفوق ويختفي.
class _Float {
  const _Float(this.emoji, this.id);
  final String emoji;
  final int id;
}

class _FloatingEmoji extends StatefulWidget {
  const _FloatingEmoji({super.key, required this.emoji});
  final String emoji;
  @override
  State<_FloatingEmoji> createState() => _FloatingEmojiState();
}

class _FloatingEmojiState extends State<_FloatingEmoji> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1700))..forward();
  @override
  void dispose() { _c.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(animation: _c, builder: (c, _) {
      final t = _c.value;
      return Positioned(
        bottom: 150 + 220 * t,
        right: 40 + 60 * t,
        child: Opacity(opacity: t < 0.75 ? 1 : (1 - (t - 0.75) / 0.25),
          child: Transform.scale(scale: 0.8 + 0.5 * t, child: Text(widget.emoji, style: const TextStyle(fontSize: 34)))),
      );
    });
  }
}
