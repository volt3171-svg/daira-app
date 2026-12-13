import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';

/// Android Firebase client options. The server credential never ships in the app.
const FirebaseOptions kFirebaseOptions = FirebaseOptions(
  apiKey: 'AIzaSyDtdlTJ_yr7cbXzbj2dGdwHcKimuafFVJo',
  appId: '1:234938698286:android:04178097e63472e0a6dbf',
  messagingSenderId: '234938698286',
  projectId: 'daira-138bf',
  storageBucket: 'daira-138bf.firebasestorage.app',
);

class PushService {
  PushService(this.api);

  final Api api;
  static const _savedToken = 'daira_push_token';
  static bool get supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<FirebaseMessaging>? _setup;
  Future<void> _work = Future.value();
  String? _uid;
  String? _token;
  SharedPreferences? _prefs;
  void Function(RemoteMessage)? onOpen;
  void Function(RemoteMessage)? onForeground;

  Future<FirebaseMessaging> _start() => _setup ??= _init().onError((error, stack) {
        _setup = null;
        Error.throwWithStackTrace(error!, stack);
      });

  Future<FirebaseMessaging> _init() async {
    if (Firebase.apps.isEmpty) await Firebase.initializeApp(options: kFirebaseOptions);
    final m = FirebaseMessaging.instance;
    _prefs ??= await SharedPreferences.getInstance();
    // Prevent Firebase from generating a new token after logout or prior to consent.
    await m.setAutoInitEnabled(false);
    m.onTokenRefresh.listen((token) {
      final uid = _uid;
      if (uid != null) unawaited(_queue(() => _sync(uid, newToken: token)));
    });
    FirebaseMessaging.onMessageOpenedApp.listen((event) => onOpen?.call(event));
    FirebaseMessaging.onMessage.listen((event) => onForeground?.call(event));
    unawaited(m.getInitialMessage().then<void>((event) {
      if (event != null) onOpen?.call(event);
    }).catchError((Object _) {}));
    return m;
  }

  Future<void> _queue(Future<void> Function() task) => _work = _work.then((_) => task()).catchError((Object _) {});

  bool _isCurrent(String uid) => _uid == uid && api.uid == uid;

  Future<AuthorizationStatus?> status() async {
    if (!supported) return null;
    try {
      return (await (await _start()).getNotificationSettings()).authorizationStatus;
    } catch (_) {
      return null;
    }
  }

  void attach(String uid) {
    if (!supported) return;
    _uid = uid;
    unawaited(_queue(() => _sync(uid)));
  }

  void resume() {
    final uid = _uid;
    if (uid != null) unawaited(_queue(() => _sync(uid)));
  }

  Future<bool> request() async {
    final uid = _uid;
    if (uid == null || !supported) return false;
    var granted = false;
    await _queue(() async {
      final m = await _start();
      if (!_isCurrent(uid)) return;
      final s = await m.requestPermission(alert: true, badge: true, sound: true);
      granted = s.authorizationStatus == AuthorizationStatus.authorized;
      if (granted && _isCurrent(uid)) await _sync(uid);
    });
    return granted;
  }

  Future<void> _sync(String uid, {String? newToken}) async {
    if (!_isCurrent(uid)) return;
    final m = await _start();
    if (!_isCurrent(uid)) return;
    final status = (await m.getNotificationSettings()).authorizationStatus;
    if (!_isCurrent(uid)) return;
    if (status != AuthorizationStatus.authorized) {
      await m.setAutoInitEnabled(false);
      final old = _token ?? _prefs?.getString(_savedToken);
      if (old != null) await _unregister(old);
      return;
    }
    await m.setAutoInitEnabled(true);
    if (!_isCurrent(uid)) return;
    final token = newToken ?? await m.getToken().timeout(const Duration(seconds: 5));
    if (!_isCurrent(uid) || token == null || token.isEmpty) return;
    final old = _token ?? _prefs?.getString(_savedToken);
    if (old != null && old != token) await _unregister(old);
    if (!_isCurrent(uid)) return;
    // Save first so logout can clean up even if the RPC response is lost.
    _token = token;
    await _prefs?.setString(_savedToken, token);
    if (_isCurrent(uid)) await api.registerDevice(token);
  }

  Future<void> _unregister(String token) async {
    try {
      await api.unregisterDevice(token).timeout(const Duration(seconds: 3));
      if (_token == token) _token = null;
      if (_prefs?.getString(_savedToken) == token) await _prefs?.remove(_savedToken);
    } catch (_) {
      // A later sync can retry. Logout also invalidates the FCM token itself.
    }
  }

  Future<void> detach() async {
    if (!supported) return;
    _uid = null;
    await _queue(() async {
      final m = await _start();
      if (_uid != null) return;
      await m.setAutoInitEnabled(false);
      final token = _token ?? _prefs?.getString(_savedToken);
      if (token != null) await _unregister(token);
      if (_uid != null) return;
      await m.deleteToken().timeout(const Duration(seconds: 3));
      _token = null;
      await _prefs?.remove(_savedToken);
    }).timeout(const Duration(seconds: 7), onTimeout: () {});
  }
}
