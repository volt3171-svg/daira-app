import 'dart:async';
import 'package:flutter/material.dart';
import 'package:livekit_client/livekit_client.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

import '../api.dart';
import '../widgets.dart';
import 'voice_room.dart';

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

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void dispose() {
    room?.disconnect();
    room?.dispose();
    super.dispose();
  }

  void _fallback() {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(MaterialPageRoute(
      builder: (_) => VoiceRoomScreen(roomId: widget.roomId, title: widget.title)));
  }

  Future<void> _start() async {
    final s = context.read<AppState>();
    try {
      final cfg = await s.api.voiceConfig();
      if (cfg['live'] != true) return _fallback();
    } catch (_) {
      return _fallback();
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
    if (e.isNotEmpty || tok['token'] == null || tok['url'] == null) return _fallback();

    try {
      final r = Room();
      r.addListener(_changed);
      await r.connect('${tok['url']}', '${tok['token']}');
      await r.localParticipant?.setMicrophoneEnabled(true);
      if (!mounted) return;
      setState(() { room = r; connecting = false; });
    } catch (ex) {
      if (!mounted) return;
      setState(() { connecting = false; err = s.err(ex); });
    }
  }

  void _changed() { if (mounted) setState(() {}); }

  Future<void> _toggleMute() async {
    final r = room;
    if (r == null) return;
    final on = !muted;
    await r.localParticipant?.setMicrophoneEnabled(!on);
    if (mounted) setState(() => muted = on);
  }

  Future<void> _leave() async {
    await room?.disconnect();
    if (mounted) Navigator.of(context).pop();
  }

  List<VoicePerson> get _people {
    final r = room;
    if (r == null) return const [];
    final out = <VoicePerson>[];
    final me = r.localParticipant;
    if (me != null) {
      out.add(VoicePerson(name: '${me.name.isEmpty ? 'أنا' : me.name}', speaking: me.isSpeaking, muted: muted, me: true));
    }
    for (final p in r.remoteParticipants.values) {
      out.add(VoicePerson(name: p.name.isEmpty ? 'عضو' : p.name, speaking: p.isSpeaking,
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
          const Icon(Icons.mic_off_rounded, size: 40, color: kMint),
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
          FilledButton(onPressed: _fallback, child: Text(s.t('voice_try_old'))),
        ]))),
      );
    }
    return Scaffold(
      body: SafeArea(child: VoiceRoomView(
        name: widget.title,
        subject: widget.subject,
        studied: widget.studied,
        people: _people,
        connecting: connecting,
        muted: muted,
        onMute: _toggleMute,
        onLeave: _leave,
      )),
    );
  }
}


/// شكل غرفة الصوت حسب تصميمه: المنصة فوق، والمستمعين شبكة، وشريط تحكم تحت.
class VoiceRoomView extends StatefulWidget {
  const VoiceRoomView({super.key, required this.name, this.subject = '', this.studied = Duration.zero,
    this.people = const [], this.connecting = false, this.muted = false, this.onMute, this.onLeave,
    this.onAdd, this.onChat, this.onReact, this.chatUnread = 0, this.pinned = '', this.pinnedBy = ''});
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
    final hint = Theme.of(context).hintColor;
    final onStage = widget.people.take(2).toList();
    final listeners = widget.people.skip(2).toList();
    final mins = _studied.inMinutes;
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: LinearGradient(
        begin: Alignment.topRight, end: Alignment.bottomLeft,
        colors: [Color(0xFF123027), Color(0xFF0C1714), Color(0xFF0A1210)])),
      child: Stack(children: [
        Positioned(top: -140, right: -100, child: IgnorePointer(child: Container(width: 400, height: 400,
          decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [
            kFabGreen.withValues(alpha: 0.34), kFabGreen.withValues(alpha: 0.0)]))))),
        SafeArea(child: Column(children: [
          Padding(padding: const EdgeInsets.fromLTRB(14, 10, 14, 0), child: Row(children: [
            GlassCircleButton(icon: Icons.keyboard_arrow_down_rounded, size: 40, iconSize: 22, onTap: () => Navigator.maybePop(context)),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(widget.name, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.right,
                style: const TextStyle(fontFamily: kHeadFont, fontSize: 19, fontWeight: FontWeight.w700)),
              const SizedBox(height: 3),
              Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                Container(width: 6, height: 6, decoration: const BoxDecoration(color: kFabGreen, shape: BoxShape.circle)),
                const SizedBox(width: 5),
                Text('${widget.people.length} شخص · $mins دقيقة',
                  style: TextStyle(fontSize: 11.5, color: hint)),
              ]),
            ])),
            const SizedBox(width: 10),
            GlassCircleButton(icon: Icons.more_horiz_rounded, size: 40, iconSize: 22, onTap: widget.onReact),
          ])),
          if (widget.connecting)
            const Expanded(child: Center(child: DairaLoader()))
          else Expanded(child: ListView(padding: const EdgeInsets.fromLTRB(14, 10, 14, 8), children: [
            Padding(padding: const EdgeInsets.only(bottom: 8, right: 4), child: Align(alignment: AlignmentDirectional.centerEnd,
              child: Text('على المنصة', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: hint)))),
            GlassPanel(radius: 26, padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 20),
              child: Row(children: [for (final p in onStage) Expanded(child: _StageTile(p: p))])),
            const SizedBox(height: 16),
            if (listeners.isNotEmpty) ...[
              Padding(padding: const EdgeInsets.only(bottom: 8, right: 4), child: Align(alignment: AlignmentDirectional.centerEnd,
                child: Text('المستمعين · ${listeners.length}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: hint)))),
              _Listeners(list: listeners),
            ],
          ])),
          if (widget.pinned.isNotEmpty) Padding(padding: const EdgeInsets.fromLTRB(14, 0, 14, 10), child: GlassPanel(
            radius: 26, padding: const EdgeInsets.fromLTRB(8, 6, 10, 6), child: Row(children: [
              const Icon(Icons.chevron_left_rounded, size: 18),
              const SizedBox(width: 4),
              Expanded(child: Text(widget.pinned, maxLines: 1, overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.right, style: TextStyle(fontSize: 12.5, color: hint))),
              const SizedBox(width: 8),
              Avatar(name: widget.pinnedBy.isEmpty ? '؟' : widget.pinnedBy, size: 26),
            ]))),
          Padding(padding: const EdgeInsets.fromLTRB(14, 0, 14, 12), child: GlassPanel(
            radius: 30, padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              _BarButton(icon: widget.muted ? Icons.mic_off_rounded : Icons.mic_rounded, danger: widget.muted, onTap: widget.onMute),
              _BarButton(icon: Icons.chat_bubble_outline_rounded, badge: widget.chatUnread, onTap: widget.onChat),
              _BarButton(icon: Icons.emoji_emotions_outlined, onTap: widget.onReact),
              _BarButton(icon: Icons.person_add_alt_1_rounded, onTap: widget.onAdd),
              _BarButton(filled: kDanger, icon: Icons.logout_rounded, onTap: widget.onLeave),
            ]),
          )),
        ])),
      ]),
    );
  }
}

class _StageTile extends StatelessWidget {
  const _StageTile({required this.p});
  final VoicePerson p;
  @override
  Widget build(BuildContext context) {
    final ring = p.speaking ? kFabGreen : (p.host ? kPaidGold : Colors.white.withValues(alpha: 0.18));
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Stack(clipBehavior: Clip.none, children: [
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(shape: BoxShape.circle,
            border: Border.all(color: ring, width: 2),
            boxShadow: p.speaking ? [BoxShadow(color: kFabGreen.withValues(alpha: 0.35), blurRadius: 22, spreadRadius: 2)] : null),
          child: Avatar(photo: p.photo, name: p.name, size: 84),
        ),
        if (p.muted) Positioned(bottom: 2, left: 0, child: Container(
          padding: const EdgeInsets.all(5),
          decoration: const BoxDecoration(color: kDanger, shape: BoxShape.circle),
          child: const Icon(Icons.mic_off_rounded, size: 12, color: Colors.white))),
      ]),
      const SizedBox(height: 8),
      Text(p.me ? 'أنت' : p.name, maxLines: 1, overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
      const SizedBox(height: 5),
      Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: (p.host ? kPaidGold : Colors.white).withValues(alpha: p.host ? 0.18 : 0.08),
          borderRadius: BorderRadius.circular(9)),
        child: Text(p.host ? 'مضيف' : 'متحدث', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700,
          color: p.host ? kPaidGold : Colors.white.withValues(alpha: 0.75)))),
      const SizedBox(height: 6),
      if (p.muted)
        const Text('مكتوم', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: kDanger))
      else
        SizedBox(height: 14, child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (var i = 0; i < 5; i++) Container(width: 3, margin: const EdgeInsets.symmetric(horizontal: 1.5),
            height: 4.0 + (i.isEven ? 8 : 3),
            decoration: BoxDecoration(color: kFabGreen, borderRadius: BorderRadius.circular(2))),
        ])),
    ]);
  }
}

class _Listeners extends StatelessWidget {
  const _Listeners({required this.list});
  final List<VoicePerson> list;
  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 4, mainAxisSpacing: 12, crossAxisSpacing: 8, childAspectRatio: 0.86),
      itemCount: list.length > 8 ? 8 : list.length,
      itemBuilder: (c, i) {
        if (i == 7 && list.length > 8) {
          final extra = list.length - 7;
          return Column(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 56, height: 56, alignment: Alignment.center,
              decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.07),
                border: Border.all(color: Colors.white.withValues(alpha: 0.12))),
              child: Text('+$extra', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800))),
            const SizedBox(height: 5),
            Text('آخرين', style: TextStyle(fontSize: 10.5, color: Theme.of(context).hintColor)),
          ]);
        }
        final p = list[i];
        return Column(mainAxisSize: MainAxisSize.min, children: [
          Stack(clipBehavior: Clip.none, children: [
            Container(padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(shape: BoxShape.circle,
                border: Border.all(color: p.speaking ? kFabGreen : Colors.transparent, width: 2)),
              child: Avatar(photo: p.photo, name: p.name, size: 50)),
            if (p.muted) Positioned(bottom: -1, left: -1, child: Container(
              padding: const EdgeInsets.all(3),
              decoration: const BoxDecoration(color: kDanger, shape: BoxShape.circle),
              child: const Icon(Icons.mic_off_rounded, size: 9, color: Colors.white))),
            if (p.raised) Positioned(top: -3, right: -3, child: Container(
              padding: const EdgeInsets.all(3),
              decoration: const BoxDecoration(color: kPaidGold, shape: BoxShape.circle),
              child: const Icon(Icons.front_hand_rounded, size: 9, color: Color(0xFF1A1206)))),
          ]),
          const SizedBox(height: 5),
          Text(p.me ? 'أنت' : p.name, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 10.5, color: Theme.of(context).hintColor)),
        ]);
      },
    );
  }
}

class _BarButton extends StatelessWidget {
  const _BarButton({required this.icon, this.onTap, this.filled, this.danger = false, this.badge = 0});
  final IconData icon;
  final VoidCallback? onTap;
  final Color? filled;
  final bool danger;
  final int badge;
  @override
  Widget build(BuildContext context) {
    final solid = filled != null;
    return SizedBox(width: 48, height: 48, child: Stack(clipBehavior: Clip.none, children: [
      Positioned.fill(child: solid
        ? Material(color: filled, shape: const CircleBorder(), child: InkWell(customBorder: const CircleBorder(), onTap: onTap,
            child: Icon(icon, size: 20, color: Colors.white)))
        : GlassCircleButton(icon: icon, size: 48, iconSize: 20, active: !danger, inactiveColor: kDanger,
            glassTint: danger ? kDanger : null, onTap: onTap)),
      if (badge > 0) Positioned(top: -2, right: -2, child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
        decoration: BoxDecoration(color: kDanger, borderRadius: BorderRadius.circular(8)),
        child: Text('$badge', style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: Colors.white)))),
    ]));
  }
}
