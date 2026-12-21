/// إشعار المكالمة الواردة والتطبيق مقفول.
///
/// الشاشة الكاملة (full-screen intent) محتاجة flutter_local_notifications،
/// والنسخة الحالية منها بتطلب compileSdk 37 والإعدادات عندنا على 36.
/// فالمسار دلوقتي: إشعار FCM عادي بأولوية عالية، والدوس عليه بيفتح شاشة الرنين.
/// الدوال دي فاضية عن قصد لحد ما نرفع compileSdk أو نعمل خدمة FCM نيتف.
import 'package:firebase_messaging/firebase_messaging.dart';

const String kCallChannel = 'daira_calls';
const int kCallNotificationId = 7301;

Future<void> initCallNotifications() async {}

Future<void> cancelCallNotification() async {}

@pragma('vm:entry-point')
Future<void> callBackgroundHandler(RemoteMessage message) async {}

Future<void> showCallNotification({required String title, required String body, required String callId}) async {}
