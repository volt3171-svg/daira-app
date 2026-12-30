// تخزين جلسة الدخول في مخزن مشفّر (Android Keystore / iOS Keychain) بدل
// SharedPreferences العادي.
//
// الهجرة: أي حد عنده جلسة محفوظة بالطريقة القديمة بتتقرا مرة واحدة وتتكتب في
// المخزن المشفّر قبل ما تتشال من القديم — فاللي مسجّل دخول بيفضل مسجّل.
// لو الكتابة المشفّرة فشلت على جهاز معيّن، بنرجع لـSharedPreferences زي الأول
// بدل ما نطرد المستخدم بره حسابه.
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// نفس مفتاح التخزين اللي supabase_flutter بيستخدمه افتراضيًا:
/// sb-<أول جزء من هوست المشروع>-auth-token
String supabaseSessionKey(String supabaseUrl) =>
    'sb-${Uri.parse(supabaseUrl).host.split('.').first}-auth-token';

class SecureSessionStorage extends LocalStorage {
  SecureSessionStorage({required this.persistSessionKey});

  final String persistSessionKey;

  // الإعداد الافتراضي في النسخة دي: AES-GCM مع مفتاح محمي في Keystore،
  // وresetOnError=true يعني لو المفتاح اتلف الجهاز بينضف نفسه بدل ما يرمي.
  static const _secure = FlutterSecureStorage();

  /// بيترجع لـSharedPreferences في حالتين: الويب (مفيش Keystore)،
  /// أو لو المخزن المشفّر رفض الشغل على الجهاز.
  SharedPreferencesLocalStorage? _fallback;

  @override
  Future<void> initialize() async {
    if (kIsWeb) return _useFallback();
    try {
      await _migrateFromPrefs();
    } catch (e) {
      debugPrint('secure_session: falling back to SharedPreferences ($e)');
      _useFallback();
    }
  }

  Future<void> _useFallback() async {
    _fallback = SharedPreferencesLocalStorage(persistSessionKey: persistSessionKey);
    await _fallback!.initialize();
  }

  /// نقل الجلسة القديمة مرة واحدة: نكتب في المشفّر الأول، وبعد ما ينجح نمسح القديم.
  Future<void> _migrateFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final old = prefs.getString(persistSessionKey);
    if (old == null || old.isEmpty) return;
    final existing = await _secure.read(key: persistSessionKey);
    if (existing == null || existing.isEmpty) {
      await _secure.write(key: persistSessionKey, value: old);
      // نتأكد إن اللي اتكتب هو اللي اتقرا قبل ما نمسح القديم.
      final check = await _secure.read(key: persistSessionKey);
      if (check != old) throw StateError('secure write mismatch');
    }
    await prefs.remove(persistSessionKey);
  }

  @override
  Future<bool> hasAccessToken() async {
    if (_fallback != null) return _fallback!.hasAccessToken();
    return (await accessToken()) != null;
  }

  @override
  Future<String?> accessToken() async {
    if (_fallback != null) return _fallback!.accessToken();
    try {
      return await _secure.read(key: persistSessionKey);
    } catch (e) {
      debugPrint('secure_session: read failed ($e)');
      return null;
    }
  }

  @override
  Future<void> persistSession(String persistSessionString) async {
    if (_fallback != null) return _fallback!.persistSession(persistSessionString);
    await _secure.write(key: persistSessionKey, value: persistSessionString);
  }

  @override
  Future<void> removePersistedSession() async {
    if (_fallback != null) return _fallback!.removePersistedSession();
    await _secure.delete(key: persistSessionKey);
    // تنضيف أي بقايا من الطريقة القديمة.
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(persistSessionKey);
  }
}
