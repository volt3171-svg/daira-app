import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../widgets.dart';
import 'voice_live.dart';
import '../strings.dart';

/// تلات اتجاهات مختلفة لشكل غرفة الصوت، عشان يتختار واحد منهم.
/// كلهم بنفس الستايل الغامق وأزرار الزجاج، والمؤقت والمكتم بالأحمر.

String _clock(Duration d) {
  final h = d.inHours, m = d.inMinutes % 60, s = d.inSeconds % 60;
  String two(int v) => v.toString().padLeft(2, '0');
  return h > 0 ? '$h:${two(m)}:${two(s)}' : '${two(m)}:${two(s)}';
}

Widget _head(BuildContext c, String name, String subject) {
  final hint = Theme.of(c).hintColor;
  return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontFamily: kHeadFont, fontSize: 18, fontWeight: FontWeight.w700)),
    if (subject.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 3),
      child: Text(subject, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: hint))),
  ]);
}

Widget _timerPill(String text) => GlassPanel(
  radius: 18, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
  child: Row(mainAxisSize: MainAxisSize.min, children: [
    Icon(Icons.timer_outlined, size: 15, color: accentNow),
    const SizedBox(width: 6),
    Text(text, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, fontFeatures: [FontFeature.tabularFigures()])),
  ]),
);

Widget _avatar(VoicePerson p, double size, {bool ring = true}) => Container(
  padding: const EdgeInsets.all(3),
  decoration: BoxDecoration(shape: BoxShape.circle,
    border: Border.all(color: p.speaking && ring ? kFabGreen : Colors.transparent, width: 2.5),
    boxShadow: p.speaking && ring ? [BoxShadow(color: kFabGreen.withValues(alpha: 0.38), blurRadius: 18, spreadRadius: 2)] : null),
  child: Avatar(photo: p.photo, name: p.name, size: size),
);

Widget _chip(VoicePerson p) {
  return GlassPanel(
    radius: 16, padding: const EdgeInsets.fromLTRB(6, 5, 10, 5),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      _avatar(p, 26, ring: false),
      const SizedBox(width: 7),
      Text(p.name, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
      const SizedBox(width: 5),
      Icon(p.muted ? Icons.mic_off_rounded : Icons.mic_rounded, size: 12, color: p.muted ? kDanger : accentNow),
    ]),
  );
}

// ───────────────────────────── أ) أوربت ─────────────────────────────
class VoiceOrbitView extends StatelessWidget {
  const VoiceOrbitView({super.key, required this.name, this.subject = '', required this.studied, required this.people,
    this.muted = false, this.onMute, this.onLeave});
  final String name, subject;
  final Duration studied;
  final List<VoicePerson> people;
  final bool muted;
  final VoidCallback? onMute, onLeave;

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(18, 14, 18, 0), child: Row(children: [
        Expanded(child: _head(context, name, subject)),
        _timerPill(_clock(studied)),
      ])),
      Expanded(child: Builder(builder: (c) {
        return Stack(alignment: Alignment.center, children: [
          Container(width: 168, height: 168, decoration: BoxDecoration(shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: 0.04),
            border: Border.all(color: Colors.white.withValues(alpha: 0.10))),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(_clock(studied), style: const TextStyle(fontFamily: kHeadFont, fontSize: 30, fontWeight: FontWeight.w700, fontFeatures: [FontFeature.tabularFigures()])),
              const SizedBox(height: 2),
              Text(T('v_study_time'), style: TextStyle(fontSize: 11.5, color: Theme.of(context).hintColor)),
              const SizedBox(height: 6),
              Text('${people.length} ${T('v_in_room')}', style: TextStyle(fontSize: 11.5, color: Theme.of(context).hintColor)),
            ])),
          for (var i = 0; i < people.length; i++)
            Align(
              alignment: Alignment(
                math.cos(-math.pi / 2 + i * 2 * math.pi / people.length) * 0.94,
                math.sin(-math.pi / 2 + i * 2 * math.pi / people.length) * 0.90,
              ),
              child: SizedBox(width: 74, child: Column(mainAxisSize: MainAxisSize.min, children: [
                _avatar(people[i], 46),
                const SizedBox(height: 5),
                Text(people[i].name, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800,
                    color: people[i].speaking ? kInk : Theme.of(context).hintColor)),
              ])),
            ),
        ]);
      })),
      Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        GlassCircleButton(icon: muted ? Icons.mic_off_rounded : Icons.mic_rounded, size: 58, iconSize: 25,
          active: !muted, inactiveColor: kDanger, glassTint: muted ? kDanger : null, onTap: onMute),
        const SizedBox(width: 16),
        GlassCircleButton(icon: Icons.call_end_rounded, size: 58, iconSize: 25,
          active: false, inactiveColor: kDanger, glassTint: kDanger, onTap: onLeave),
      ])),
    ]);
  }
}

// ───────────────────────────── ب) فوكس ─────────────────────────────
class VoiceFocusView extends StatefulWidget {
  const VoiceFocusView({super.key, required this.name, this.subject = '', required this.studied, required this.people,
    this.muted = false, this.onMute, this.onLeave});
  final String name, subject;
  final Duration studied;
  final List<VoicePerson> people;
  final bool muted;
  final VoidCallback? onMute, onLeave;
  @override
  State<VoiceFocusView> createState() => _VoiceFocusViewState();
}

class _VoiceFocusViewState extends State<VoiceFocusView> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat(reverse: true);

  @override
  void dispose() { _c.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final hint = Theme.of(context).hintColor;
    final speaker = widget.people.where((p) => p.speaking).firstOrNull ?? widget.people.firstOrNull;
    final rest = widget.people.where((p) => p != speaker).toList();
    return Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(18, 14, 18, 0), child: Row(children: [
        Expanded(child: _head(context, widget.name, widget.subject)),
        _timerPill(_clock(widget.studied)),
      ])),
      const Spacer(),
      if (speaker != null) ...[
        _avatar(speaker, 128),
        const SizedBox(height: 14),
        Text(speaker.me ? '${speaker.name} (${T('v_you')})' : speaker.name,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        AnimatedBuilder(
          animation: _c,
          builder: (c, _) => SizedBox(height: 26, child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var i = 0; i < 9; i++) Container(
              width: 4, margin: const EdgeInsets.symmetric(horizontal: 2.5),
              height: 6 + 18 * ((math.sin((i + _c.value * 4) * 0.9) + 1) / 2),
              decoration: BoxDecoration(color: kFabGreen.withValues(alpha: 0.85), borderRadius: BorderRadius.circular(3)),
            ),
          ])),
        ),
      ],
      const Spacer(),
      if (rest.isNotEmpty) SizedBox(height: 78, child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: rest.length,
        separatorBuilder: (_, __) => const SizedBox(width: 14),
        itemBuilder: (c, i) => Column(children: [
          _avatar(rest[i], 42),
          const SizedBox(height: 4),
          SizedBox(width: 56, child: Text(rest[i].name, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center,
            style: TextStyle(fontSize: 10.5, color: hint))),
        ]))),
      const SizedBox(height: 12),
      Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), child: GlassPanel(
        radius: 30, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
          GlassCircleButton(icon: widget.muted ? Icons.mic_off_rounded : Icons.mic_rounded, size: 52, iconSize: 23,
            active: !widget.muted, inactiveColor: kDanger, glassTint: widget.muted ? kDanger : null, onTap: widget.onMute),
          const SizedBox(width: 14),
          Text('${widget.people.length} ${T('v_in_room')}', style: TextStyle(fontSize: 12, color: hint)),
          const SizedBox(width: 14),
          GlassCircleButton(icon: Icons.call_end_rounded, size: 52, iconSize: 23,
            active: false, inactiveColor: kDanger, glassTint: kDanger, onTap: widget.onLeave),
        ]),
      )),
    ]);
  }
}

// ──────────────────────────── ج) فل بليد ────────────────────────────
class VoiceFloatView extends StatelessWidget {
  const VoiceFloatView({super.key, required this.name, this.subject = '', required this.studied, required this.people,
    this.muted = false, this.onMute, this.onLeave});
  final String name, subject;
  final Duration studied;
  final List<VoicePerson> people;
  final bool muted;
  final VoidCallback? onMute, onLeave;

  @override
  Widget build(BuildContext context) {
    final hint = Theme.of(context).hintColor;
    return Stack(children: [
      Positioned.fill(child: DecoratedBox(decoration: const BoxDecoration(gradient: LinearGradient(
        begin: Alignment.topLeft, end: Alignment.bottomRight,
        colors: [Color(0xFF0E1B18), Color(0xFF101827), Color(0xFF16121F)])))),
      Positioned.fill(child: CustomPaint(painter: _GridPainter())),
      Positioned(top: 14, left: 18, right: 18, child: Row(children: [
        Expanded(child: _head(context, name, subject)),
        _timerPill(_clock(studied)),
      ])),
      Positioned.fill(child: LayoutBuilder(builder: (c, box) {
        const spots = [0.22, 0.40, 0.62, 0.80, 0.31, 0.71];
        const xs = [0.30, 0.66, 0.24, 0.62, 0.46, 0.42];
        return Stack(children: [
          for (var i = 0; i < people.length && i < spots.length; i++)
            Positioned(
              top: box.maxHeight * spots[i],
              left: (box.maxWidth - 150) * xs[i],
              child: _chip(people[i])),
        ]);
      })),
      Positioned(left: 0, right: 0, bottom: 18, child: Center(child: GlassPanel(
        radius: 34, padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          GlassCircleButton(icon: muted ? Icons.mic_off_rounded : Icons.mic_rounded, size: 52, iconSize: 23,
            active: !muted, inactiveColor: kDanger, glassTint: muted ? kDanger : null, onTap: onMute),
          const SizedBox(width: 12),
          Text('${people.length} ${T('v_in_room')}', style: TextStyle(fontSize: 12, color: hint)),
          const SizedBox(width: 12),
          GlassCircleButton(icon: Icons.call_end_rounded, size: 52, iconSize: 23,
            active: false, inactiveColor: kDanger, glassTint: kDanger, onTap: onLeave),
        ]),
      ))),
    ]);
  }
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = Colors.white.withValues(alpha: 0.045)..strokeWidth = 1;
    const step = 46.0;
    for (var x = 0.0; x < size.width; x += step) canvas.drawLine(Offset(x, 0), Offset(x, size.height), p);
    for (var y = 0.0; y < size.height; y += step) canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
  }
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
