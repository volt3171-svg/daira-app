import 'dart:async';
import 'package:flutter/material.dart';
import 'package:livekit_client/livekit_client.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

import '../api.dart';
import '../widgets.dart';
import 'voice_room.dart';

/// المكالمة الصوتية الجديدة لغرف المذاكرة (LiveKit).
/// لو التشغيل مقفول أو المفاتيح لسه مركبتش أو الحساب مش برو، بترجع للصوت القديم
/// (جيتسي) على طول عشان مفيش حاجة تبوظ.
class VoiceLiveScreen extends StatefulWidget {
  const VoiceLiveScreen({super.key, required this.roomId, required this.title});
  final int roomId;
  final String title;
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

  int get _count => (room?.remoteParticipants.length ?? 0) + (room == null ? 0 : 1);

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: Text(widget.title, maxLines: 1, overflow: TextOverflow.ellipsis)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.graphic_eq_rounded, size: 44, color: kMint),
            const SizedBox(height: 14),
            if (connecting) const DairaLoader(),
            if (!connecting && proOnly) ...[
              Text(s.t('voice_pro_only'), textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Text(s.t('voice_pro_hint'), textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: Theme.of(context).hintColor)),
              const SizedBox(height: 16),
              FilledButton(onPressed: () => Navigator.of(context).pop(), child: Text(s.t('ok'))),
            ],
            if (!connecting && err != null && !proOnly) ...[
              Text(err!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(onPressed: _fallback, child: Text(s.t('voice_try_old'))),
            ],
            if (room != null) ...[
              Text(s.t('voice_in_room'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text('${s.t('voice_people')}: $_count', style: TextStyle(fontSize: 13, color: Theme.of(context).hintColor)),
              const SizedBox(height: 24),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                GlassCircleButton(
                  icon: muted ? Icons.mic_off_rounded : Icons.mic_rounded,
                  size: 58, iconSize: 26,
                  active: !muted, inactiveColor: kDanger,
                  onTap: _toggleMute,
                ),
                const SizedBox(width: 16),
                GlassCircleButton(icon: Icons.call_end_rounded, size: 58, iconSize: 26,
                  active: false, inactiveColor: kDanger, onTap: _leave),
              ]),
            ],
          ]),
        ),
      ),
    );
  }
}
