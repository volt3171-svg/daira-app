import 'package:livekit_client/livekit_client.dart';

import 'bubble.dart';

/// المكالمة نفسها بتفضل شغالة برّه شاشة الغرفة: الشاشة بتتقفل والغرفة لأ،
/// عشان الصوت يفضل ماشي والأيقونة العايمة ترجّعه للغرفة في أي وقت.
class RoomSession {
  static Room? room;
  static int roomId = 0;
  static String title = '';
  static bool muted = false;
  /// شاشة الغرفة مفتوحة دلوقتي؟
  static bool screenOpen = false;

  static bool get active => room != null;

  static bool matches(int id) => room != null && roomId == id;

  static void keep(Room r, int id, String t) {
    room = r;
    roomId = id;
    title = t;
  }

  static Future<void> leave() async {
    final r = room;
    room = null;
    roomId = 0;
    title = '';
    muted = false;
    await RoomBubble.hide();
    try {
      await r?.disconnect();
      await r?.dispose();
    } catch (_) {}
  }
}
