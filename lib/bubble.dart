import 'package:flutter/services.dart';

/// الأيقونة العايمة برّه التطبيق: شغالة بـ Overlay على أندرويد.
class RoomBubble {
  static const _ch = MethodChannel('daira/bubble');
  static bool showing = false;

  /// بيتنده لما يدوس على الأيقونة والتطبيق يتفتح: الغرفة اللي يتفتحها.
  static void Function(int roomId, String title)? onOpenRoom;

  static Future<void> init() async {
    _ch.setMethodCallHandler((call) async {
      if (call.method == 'openRoom') {
        final m = Map<String, dynamic>.from(call.arguments as Map);
        onOpenRoom?.call((m['room'] as num?)?.toInt() ?? 0, '${m['title'] ?? ''}');
      }
      return null;
    });
  }

  static Future<bool> canDraw() async {
    try { return await _ch.invokeMethod<bool>('canDraw') ?? false; } catch (_) { return false; }
  }

  static Future<void> requestPermission() async {
    try { await _ch.invokeMethod('requestPermission'); } catch (_) {}
  }

  static Future<void> show(int roomId, String title) async {
    try {
      await _ch.invokeMethod('show', {'room': roomId, 'title': title});
      showing = true;
    } catch (_) {}
  }

  static Future<void> hide() async {
    try { await _ch.invokeMethod('hide'); } catch (_) {}
    showing = false;
  }
}
