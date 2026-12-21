import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// إشعار المكالمة الواردة بشاشة كاملة: بيظهر والتطبيق مقفول أو في الخلفية،
/// وبيفتح شاشة الرنين على طول من غير ما المستخدم يدوس على الإشعار.
const String kCallChannel = 'daira_calls';
const int kCallNotificationId = 7301;

final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();

Future<void> initCallNotifications() async {
  const android = AndroidInitializationSettings('@mipmap/ic_launcher');
  await _plugin.initialize(settings: const InitializationSettings(android: android));
  final androidImpl = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
  await androidImpl?.createNotificationChannel(const AndroidNotificationChannel(
    kCallChannel,
    'المكالمات',
    description: 'رنين المكالمات الفردية',
    importance: Importance.max,
    playSound: true,
    enableVibration: true,
  ));
}

Future<void> cancelCallNotification() async {
  try {
    await _plugin.cancel(id: kCallNotificationId);
  } catch (_) {}
}

/// بيتنده من الـ isolate الخلفي لما إشعار مكالمة يوصل والتطبيق مقفول.
@pragma('vm:entry-point')
Future<void> callBackgroundHandler(RemoteMessage message) async {
  if ('${message.data['kind']}' != 'call') return;
  await initCallNotifications();
  await showCallNotification(
    title: '${message.data['call_title'] ?? 'مكالمة واردة'}',
    body: '${message.data['call_body'] ?? ''}',
    callId: '${message.data['ref'] ?? ''}',
  );
}

Future<void> showCallNotification({required String title, required String body, required String callId}) async {
  const android = AndroidNotificationDetails(
    kCallChannel,
    'المكالمات',
    channelDescription: 'رنين المكالمات الفردية',
    importance: Importance.max,
    priority: Priority.max,
    category: AndroidNotificationCategory.call,
    fullScreenIntent: true,
    ongoing: true,
    autoCancel: false,
    visibility: NotificationVisibility.public,
  );
  try {
    await _plugin.show(id: kCallNotificationId, title: title, body: body,
        notificationDetails: const NotificationDetails(android: android), payload: callId);
  } catch (_) {}
}
