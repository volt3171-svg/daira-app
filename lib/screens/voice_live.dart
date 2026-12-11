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
  const VoicePerson({required this.name, this.photo, this.speaking = false, this.muted = false, this.me = false});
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

/// شكل غرفة الصوت: اسم الغرفة والموضوع، المؤقت المشترك، شبكة الناس، وأزرار الزجاج.
class VoiceRoomView extends StatefulWidget {
  const VoiceRoomView({super.key, required this.name, this.subject = '', this.studied = Duration.zero,
    this.people = const [], this.connecting = false, this.muted = false, this.onMute, this.onLeave});
  final String name;
  final String subject;
  final Duration studied;
  final List<VoicePerson> people;
  final bool connecting;
  final bool muted;
  final VoidCallback? onMute;
  final VoidCallback? onLeave;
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

  String _clock(Duration d) {
    final h = d.inHours, m = d.inMinutes % 60, s = d.inSeconds % 60;
    String two(int v) => v.toString().padLeft(2, '0');
    return h > 0 ? '$h:${two(m)}:${two(s)}' : '${two(m)}:${two(s)}';
  }

  @override
  Widget build(BuildContext context) {
    final hint = Theme.of(context).hintColor;
    return Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(18, 14, 18, 6), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(widget.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontFamily: kHeadFont, fontSize: 19, fontWeight: FontWeight.w700)),
            if (widget.subject.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 3),
              child: Text(widget.subject, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, color: hint))),
          ])),
          _TimerPill(text: _clock(_studied)),
        ]),
      ])),
      Expanded(child: widget.connecting
        ? const Center(child: DairaLoader())
        : widget.people.isEmpty
          ? Center(child: Text('مستني حد يدخل', style: TextStyle(color: hint, fontSize: 13)))
          : Center(child: SingleChildScrollView(child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: GridView.builder(
                shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 0.98),
                itemCount: widget.people.length,
                itemBuilder: (c, i) => _PersonTile(p: widget.people[i])))))),
      Padding(padding: const EdgeInsets.fromLTRB(16, 6, 16, 14), child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        GlassCircleButton(
          icon: widget.muted ? Icons.mic_off_rounded : Icons.mic_rounded,
          size: 60, iconSize: 26,
          active: !widget.muted,
          inactiveColor: kDanger,
          glassTint: widget.muted ? kDanger : null,
          onTap: widget.onMute,
        ),
        const SizedBox(width: 18),
        GlassCircleButton(icon: Icons.call_end_rounded, size: 60, iconSize: 26,
          active: false, inactiveColor: kDanger, glassTint: kDanger, onTap: widget.onLeave),
      ])),
    ]);
  }
}

class _TimerPill extends StatelessWidget {
  const _TimerPill({required this.text});
  final String text;
  @override
  Widget build(BuildContext context) {
    return GlassPanel(
      radius: 18, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.timer_outlined, size: 15, color: kMint),
        const SizedBox(width: 6),
        Text(text, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, fontFeatures: [FontFeature.tabularFigures()])),
      ]),
    );
  }
}

class _PersonTile extends StatelessWidget {
  const _PersonTile({required this.p});
  final VoicePerson p;
  @override
  Widget build(BuildContext context) {
    final hint = Theme.of(context).hintColor;
    return GlassPanel(
      radius: 20,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      child: LayoutBuilder(builder: (c, box) {
        final av = (box.maxWidth * 0.42).clamp(36.0, 60.0);
        return Column(mainAxisAlignment: MainAxisAlignment.center, mainAxisSize: MainAxisSize.min, children: [
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(shape: BoxShape.circle,
              border: Border.all(color: p.speaking ? kFabGreen : Colors.transparent, width: 2.5),
              boxShadow: p.speaking ? [BoxShadow(color: kFabGreen.withValues(alpha: 0.35), blurRadius: 16, spreadRadius: 1)] : null),
            child: Avatar(photo: p.photo, name: p.name, size: av),
          ),
          const SizedBox(height: 7),
          Flexible(child: Text(p.me ? '${p.name} (إنت)' : p.name, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: p.speaking ? kInk : hint))),
          const SizedBox(height: 3),
          Icon(p.muted ? Icons.mic_off_rounded : Icons.mic_rounded, size: 13, color: p.muted ? kDanger : kMint),
        ]);
      }),
    );
  }
}
