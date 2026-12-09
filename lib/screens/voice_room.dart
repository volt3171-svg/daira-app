import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import '../api.dart';
import '../strings.dart';
import '../widgets.dart';

/// اسم الغرفة على جيتسي. بيتغيّر مع كل ساعة عشان الرابط ميتعادش استخدامه،
/// وكل اللي في نفس الغرفة في نفس الساعة بيدخلوا نفس المكان.
String jitsiRoomName(int roomId, {DateTime? now}) {
  final t = (now ?? DateTime.now()).toUtc().add(const Duration(hours: 2)); // القاهرة
  final stamp = '${t.year}${t.month.toString().padLeft(2, '0')}${t.day.toString().padLeft(2, '0')}'
      '${t.hour.toString().padLeft(2, '0')}';
  return 'daira-room-$roomId-$stamp';
}

String jitsiUrl(int roomId, {DateTime? now}) {
  final room = jitsiRoomName(roomId, now: now);
  return 'https://meet.jit.si/$room'
      '#config.prejoinPageEnabled=false'
      '&config.startWithAudioMuted=false'
      '&config.startWithVideoMuted=true'
      '&config.disableDeepLinking=true'
      '&config.prejoinConfig.enabled=false';
}

/// غرفة صوت بسيطة: مفيش أي plugin للصوت في التطبيق، الصفحة بتاعت جيتسي هي اللي
/// بتشغّل المايك، والتطبيق بس بيدّيها الإذن.
class VoiceRoomScreen extends StatefulWidget {
  const VoiceRoomScreen({super.key, required this.roomId, required this.title});
  final int roomId;
  final String title;
  @override
  State<VoiceRoomScreen> createState() => _VoiceRoomScreenState();
}

class _VoiceRoomScreenState extends State<VoiceRoomScreen> {
  WebViewController? _c;
  bool _denied = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    final mic = await Permission.microphone.request();
    if (!mounted) return;
    if (!mic.isGranted) {
      setState(() => _denied = true);
      return;
    }
    final controller = WebViewController.fromPlatformCreationParams(
      const PlatformWebViewControllerCreationParams(),
    );
    controller
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF0B0B0F))
      ..setNavigationDelegate(NavigationDelegate(
        onNavigationRequest: (r) =>
            r.url.startsWith('https://meet.jit.si') ? NavigationDecision.navigate : NavigationDecision.prevent,
        onWebResourceError: (e) {
          if (e.isForMainFrame == true && mounted) setState(() => _failed = true);
        },
      ));
    final platform = controller.platform;
    if (platform is AndroidWebViewController) {
      await platform.setMediaPlaybackRequiresUserGesture(false);
      await platform.setOnPlatformPermissionRequest((request) async {
        final ok = await Permission.microphone.request();
        if (ok.isGranted) {
          request.grant();
        } else {
          request.deny();
        }
      });
    }
    await controller.loadRequest(Uri.parse(jitsiUrl(widget.roomId)));
    if (!mounted) return;
    setState(() => _c = controller);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      backgroundColor: const Color(0xFF0B0B0F),
      appBar: AppBar(
        title: Text('${s.t('room_voice')} · ${widget.title}', maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
      body: _denied
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(s.t('room_voice_mic'), textAlign: TextAlign.center),
              ),
            )
          : _failed
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(s.t('room_voice_off'), textAlign: TextAlign.center),
                  ),
                )
              : (_c == null
                  ? const Center(child: DairaLoader())
                  : WebViewWidget(controller: _c!)),
    );
  }
}
