import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'api.dart';

/// Firebase client options for the Daira project (no google-services.json needed).
const FirebaseOptions kFirebaseOptions = FirebaseOptions(
  apiKey: 'AIzaSyDtdlTJ_yr7cbXzbj2dGdwHcKimuafFVJo',
  appId: '1:234938698286:android:04178097e63472e0a6dbf',
  messagingSenderId: '234938698286',
  projectId: 'daira-138bf',
  storageBucket: 'daira-138bf.firebasestorage.app',
);

bool _started = false;

/// Registers this device for push. Safe to call more than once; never throws.
Future<void> initPush(Api api) async {
  if (kIsWeb || _started) return;
  _started = true;
  try {
    await Firebase.initializeApp(options: kFirebaseOptions);
    final m = FirebaseMessaging.instance;
    await m.requestPermission(alert: true, badge: true, sound: true);
    final t = await m.getToken();
    if (t != null && t.isNotEmpty) await api.registerDevice(t);
    m.onTokenRefresh.listen((t) {
      api.registerDevice(t).catchError((_) {});
    });
  } catch (_) {
    _started = false;
  }
}
