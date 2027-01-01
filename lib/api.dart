import 'dart:io';
import 'dart:async';
import 'dart:convert';
import 'dart:isolate';
import 'package:http/http.dart' as http;
import 'package:image/image.dart' as image_lib;
import 'package:flutter/foundation.dart';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'room_session.dart';
import 'secure_session.dart';
import 'strings.dart';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'google_button.dart';
import 'voice_notes.dart';
import 'glass_theme.dart';

/// Set at build time:
///   --dart-define=SUPABASE_URL=https://xxxx.supabase.co --dart-define=SUPABASE_KEY=sb_publishable_...
const String kSupabaseUrl = String.fromEnvironment('SUPABASE_URL', defaultValue: 'https://CHANGE-ME.supabase.co');
const String kSupabaseKey = String.fromEnvironment('SUPABASE_KEY', defaultValue: 'CHANGE-ME');
bool get kConfigured => !kSupabaseUrl.contains('CHANGE-ME') && !kSupabaseKey.contains('CHANGE-ME');

/// نوع شارة التوثيق من صف بروفايل: owner / verified / فاضي.
String _vkind(dynamic p) {
  if (p is! Map) return '';
  final k = '${p['verified_kind'] ?? ''}'.trim().toLowerCase();
  if (k == 'owner' || k == 'verified') return k;
  final v = p['verified'];
  if (v == true || v == 'true' || v == 1) return 'verified';
  return '';
}

class ApiError implements Exception {
  final String code;

  /// رسالة جاهزة للعرض (بترجع زي ما هي، مش بتترجم من الخريطة).
  final String? msg;
  ApiError(this.code, [this.msg]);
  @override
  String toString() => code;
}

const _known = {
  'blocked', 'bad_target', 'friends_only', 'group_limit', 'not_found', 'removed_from_group', 'forbidden', 'already_reported',
  'invalid_invite', 'invite_required', 'bad_phone', 'banned', 'suspended',
  'bad_username', 'username_taken', 'username_cooldown', 'reserved_username',
  'bad_email', 'email_taken', 'weak_password', 'too_many_requests',
};

/// بيفرّق بين «مفيش نت عندك» و«السيرفر مش بيرد»: لو الاسم مش بيتحلّ يبقى النت،
/// ولو بيتحلّ والسيرفر ما ردّش يبقى السيرفر.
Future<ApiError> _wrapAsync(Object e) async {
  final err = _wrap(e);
  if (err.code != 'network') return err;
  try {
    final list = await InternetAddress.lookup('nwcbwtfwxbiyyqmkcwtk.supabase.co')
        .timeout(const Duration(seconds: 5));
    if (list.isEmpty) return ApiError('no_internet');
  } on SocketException {
    return ApiError('no_internet');
  } catch (_) {
    return ApiError('no_internet');
  }
  return ApiError('server_down');
}

/// للاختبارات: نفس تحويل الأخطاء اللي التطبيق بيستخدمه.
@visibleForTesting
ApiError wrapError(Object e) => _wrap(e);

ApiError _wrap(Object e) {
  if (e is ApiError) return e;
  if (e is PostgrestException) {
    final m = e.message.trim();
    for (final k in _known) { if (m.contains(k)) return ApiError(k); }
    // الدوال بترمي كود لوحده زي has_bookings؛ نرجّعه زي ما هو عشان الشاشة تترجمه
    final bare = RegExp(r'^([a-z][a-z0-9_]{2,40})$').firstMatch(m);
    if (bare != null) return ApiError(bare.group(1)!);
    final inside = RegExp(r'\b([a-z][a-z0-9_]{2,40})\b').firstMatch(m);
    if (e.code == 'P0001' && inside != null) return ApiError(inside.group(1)!);
    if (e.code == '42501' || e.code == 'PGRST301') return ApiError('forbidden');
    return ApiError('error');
  }
  if (e is AuthException) {
    final m = e.message.toLowerCase();
    if (m.contains('not confirmed') || m.contains('email_not_confirmed')) return ApiError('email_not_confirmed');
    if (m.contains('invalid login') || m.contains('invalid_credentials')) return ApiError('bad_credentials');
    if (m.contains('banned') || m.contains('ban')) return ApiError('banned');
    if (m.contains('already registered') || m.contains('already been registered')) return ApiError('already_registered');
    if (m.contains('password')) return ApiError('weak_password');
    if (m.contains('rate') || m.contains('too many')) return ApiError('too_many_requests');
    if (m.contains('database error saving')) return ApiError('invalid_invite');
    return ApiError('error');
  }
  if (e is StorageException) return ApiError('error');
  if (e is FunctionException) {
    // دوال السيرفر بترجّع سبب الخطأ في details (ماب أو نص JSON).
    // قبل كده كان أي خطأ من دالة بيطلع «مفيش اتصال بالسيرفر» وده كان مضلل.
    var code = '';
    final d = e.details;
    if (d is Map) {
      code = '${d['error'] ?? d['reason'] ?? d['message'] ?? ''}'.trim();
    } else if (d is String && d.trim().isNotEmpty) {
      try {
        final j = jsonDecode(d);
        if (j is Map) code = '${j['error'] ?? j['reason'] ?? j['message'] ?? ''}'.trim();
      } catch (_) {}
    }
    if (code.isNotEmpty) {
      final low = code.toLowerCase();
      if (low == 'already_confirmed') return ApiError('already_confirmed');
      if (low.contains('not confirmed') || low.contains('not_confirmed')) return ApiError('email_not_confirmed');
      if (low.contains('already registered') || low.contains('already been registered')) return ApiError('already_registered');
      if (low.contains('rate') || low.contains('too many')) return ApiError('too_many_requests');
      if (low.contains('password')) return ApiError('weak_password');
      if (RegExp(r'^[a-z][a-z0-9_]{2,40}$').hasMatch(low)) return ApiError(low);
      return ApiError('error');
    }
    if (e.status == 0) return ApiError('network');
    if (e.status == 429) return ApiError('too_many_requests');
    if (e.status == 401 || e.status == 403) return ApiError('forbidden');
    if (e.status >= 500) return ApiError('server_down');
    return ApiError('server_error');
  }
  return ApiError('network');
}

String _phoneAlias(String p) => '$p@phone.lammetna.app';
String _loginEmail(String id) {
  final v = id.trim();
  if (v.contains('@')) return v.toLowerCase();
  return _phoneAlias(v.replaceAll(RegExp(r'[\s-]'), ''));
}

/// Thin layer over Supabase. Keeps the shapes the screens already use.
class Api {
  SupabaseClient get sb => Supabase.instance.client;
  String? get uid => sb.auth.currentUser?.id;
  final Map<String, Map<String, dynamic>> _people = {};
  final Map<String, (String, DateTime)> _urls = {};

  Future<T> _run<T>(Future<T> Function() f) async {
    try { return await f(); } catch (e) { throw await _wrapAsync(e); }
  }

  Future<dynamic> rpc(String fn, [Map<String, dynamic>? p]) => _run(() => sb.rpc(fn, params: p));

  /// مسح كل الكاش المحلي: روابط التخزين الموقعة وبيانات الأعضاء.
  /// بيتنادى عند تسجيل الخروج عشان حساب تاني على نفس الجهاز ميشوفش حاجة.
  void clearCache() {
    _urls.clear();
    _people.clear();
  }

  /// الحظر المؤقت على العضو نفسه (لو فيه حظر شغال بترجع السبب وميعاد الانتهاء).
  Future<Map<String, dynamic>> myActiveBan() async {
    try {
      final r = await rpc('my_active_ban');
      if (r is Map) return Map<String, dynamic>.from(r);
    } catch (_) {}
    return const {};
  }

  // ---- images (private buckets, short-lived signed links, cached)
  Future<String?> signedUrl(String bucket, String path) async {
    final k = '$bucket/$path';
    final c = _urls[k];
    if (c != null && c.$2.isAfter(DateTime.now())) return c.$1;
    try {
      final u = await sb.storage.from(bucket).createSignedUrl(path, 3600);
      _urls[k] = (u, DateTime.now().add(const Duration(minutes: 50)));
      return u;
    } catch (_) { return null; }
  }

  /// رفع بسيط مع إعادة محاولة (٣ مرات) — الشبكة بتقطع كتير على الموبايل.
  Future<T> _withRetry<T>(Future<T> Function() job, {int tries = 3}) async {
    Object? last;
    for (var i = 0; i < tries; i++) {
      try {
        return await job();
      } catch (e) {
        last = e;
        if (i < tries - 1) {
          await Future<void>.delayed(Duration(milliseconds: 400 * (i + 1)));
        }
      }
    }
    throw last!;
  }

  Future<String> _upload(String bucket, String path, XFile f, {void Function(double)? onProgress}) async {
    var bytes = await f.readAsBytes();
    final n = f.name.toLowerCase();
    var type = n.endsWith('.png') ? 'image/png' : n.endsWith('.webp') ? 'image/webp' : 'image/jpeg';
    // ضغط الصور قبل الرفع: أقصى بعد ١٦٠٠ بكسل وJPEG ٨٠. الصورة بتفضل شبه
    // نفس الشكل والملف بيبقى أصغر بكتير، فالرفع على نت بطيء بيخلص أسرع.
    if (type != 'image/webp' && bytes.length > 300 * 1024) {
      try {
        final small = await Isolate.run(() => _shrinkImage(bytes));
        if (small != null && small.length < bytes.length) {
          bytes = small;
          type = 'image/jpeg';
        }
      } catch (_) {}
    }
    onProgress?.call(0);
    final total = bytes.length;
    // رفع متدفق: بنبعت الملف على قطع ونحدّث النسبة، بدل ما المستخدم يقعد
    // قدام spinner من غير ما يعرف وصل فين.
    await _withRetry(() async {
      final req = http.StreamedRequest('POST', Uri.parse('$kSupabaseUrl/storage/v1/object/$bucket/$path'));
      final token = sb.auth.currentSession?.accessToken;
      req.headers['apikey'] = kSupabaseKey;
      if (token != null) req.headers['Authorization'] = 'Bearer $token';
      req.headers['Content-Type'] = type;
      req.headers['x-upsert'] = 'true';
      req.contentLength = total;
      const chunk = 32 * 1024;
      var sent = 0;
      for (var i = 0; i < total; i += chunk) {
        final end = (i + chunk).clamp(0, total);
        req.sink.add(bytes.sublist(i, end));
        sent = end;
        onProgress?.call(sent / total);
        await Future<void>.delayed(Duration.zero);
      }
      // لازم نقفل الـsink: من غيره الطلب مبيخلصش والرفع بيفضل معلق.
      final sending = req.send();
      await req.sink.close();
      final res = await sending.timeout(const Duration(seconds: 120));
      await res.stream.drain<void>();
      if (res.statusCode >= 300) throw ApiError('upload_${res.statusCode}');
      onProgress?.call(1);
    });
    return path;
  }

  /// بيصغّر الصورة لأقصى بعد ١٦٠٠ بكسل ويحوّلها JPEG بجودة ٨٠.
  /// بيرجع null لو الصورة مش قابلة للقراءة أو الحجم مش بيوفر حاجة.
  static Uint8List? _shrinkImage(Uint8List bytes) {
    try {
      final decoded = image_lib.decodeImage(bytes);
      if (decoded == null) return null;
      final long = decoded.width >= decoded.height ? decoded.width : decoded.height;
      final out = long > 1600
          ? (decoded.width >= decoded.height
              ? image_lib.copyResize(decoded,
                  width: 1600, interpolation: image_lib.Interpolation.average)
              : image_lib.copyResize(decoded,
                  height: 1600, interpolation: image_lib.Interpolation.average))
          : decoded;
      return image_lib.encodeJpg(out, quality: 80);
    } catch (_) {
      return null;
    }
  }

  // ---- people cache (names and photos for message senders)
  Future<void> _loadPeople(Iterable<String> ids) async {
    final miss = ids.where((i) => !_people.containsKey(i)).toSet().toList();
    if (miss.isEmpty) return;
    final r = await sb.from('public_profiles').select('id,name,photo,verified,verified_kind').inFilter('id', miss);
    for (final p in r) { _people[p['id']] = Map<String, dynamic>.from(p); }
  }

  Future<List<Map<String, dynamic>>> enrich(List rows) async {
    final out = rows.map((x) => Map<String, dynamic>.from(x)).toList();
    await _loadPeople(out.map((m) => m['sender_id'] as String));
    for (final m in out) {
      final p = _people[m['sender_id']];
      m['sender_name'] = p?['name'] ?? '?';
      m['sender_photo'] = p?['photo'];
      m['sender_verified'] = _vkind(p);
      final raw = m['message_reactions'];
      m['rx'] = rxCounts(raw);
      m['my_rx'] = rxMine(raw, uid);
    }
    return out;
  }

  Future<Map<String, dynamic>?> conv(int id) async {
    final r = await rpc('my_conversations') as List;
    for (final c in r) { if (c['id'] == id) return _convShape(c); }
    return null;
  }

  Map<String, dynamic> _convShape(dynamic c) => convShape(c);

  // ---- REST-style routes used by the screens
  Future<dynamic> get(String path) async {
    final u = Uri.parse(path);
    final q = u.queryParameters;
    final seg = u.pathSegments; // api, ...
    switch (seg[1]) {
      case 'conversations':
        if (seg.length == 2) {
          final r = await rpc('my_conversations') as List;
          return r.map(_convShape).toList();
        }
        final cid = int.parse(seg[2]);
        var qb = sb.from('messages').select().eq('conv_id', cid).eq('deleted', false);
        if (q['before'] != null) qb = qb.lt('id', int.parse(q['before']!));
        final rows = await _run(() => qb.order('id', ascending: false).limit(40));
        return (await enrich(rows.reversed.toList()));
      case 'groups':
        if (seg.length == 2) return rpc('list_groups', {'p_q': q['q'] ?? '', 'p_kind': q['kind']});
        final cid = int.parse(seg[2]);
        return await groupInfo(cid);
      case 'users':
        if (seg.length == 2) return rpc('search_users', {'p_q': q['q'] ?? ''});
        final r = await rpc('get_user', {'p_id': seg[2]}) as List;
        if (r.isEmpty) throw ApiError('not_found');
        return Map<String, dynamic>.from(r.first);
      case 'blocks':
        final b = await _run(() => sb.from('blocks').select('blocked_id'));
        final ids = b.map((x) => x['blocked_id'] as String).toList();
        if (ids.isEmpty) return [];
        final r = await sb.from('public_profiles').select('id,name,photo').inFilter('id', ids);
        return r;
      case 'me':
        if (seg.length > 2 && seg[2] == 'points') {
          final p = await _run(() => sb.from('profiles').select('points').eq('id', uid!).single());
          final log = await _run(() => sb.from('points_log').select('delta,reason,created_at').eq('user_id', uid!).order('id', ascending: false).limit(50));
          return {'points': p['points'], 'log': log};
        }
        return me();
    }
    throw ApiError('error');
  }

  Future<Map<String, dynamic>> me() async {
    final p = await _run(() => sb.from('profiles').select('id,name,bio,city,school,photo,points,role,phone,email,username,verified,verified_kind').eq('id', uid!).single());
    return Map<String, dynamic>.from(p);
  }

  Future<dynamic> post(String path, [Map<String, dynamic>? b]) async {
    final seg = Uri.parse(path).pathSegments;
    switch (seg[1]) {
      case 'conversations':
        if (seg[2] == 'dm') {
          final id = await rpc('get_or_create_dm', {'p_other': b!['userId']});
          return (await conv(id)) ?? {'id': id, 'type': 'dm'};
        }
        if (seg[3] == 'read') { await rpc('mark_read', {'p_cid': int.parse(seg[2])}); return {}; }
        if (seg[3] == 'messages') {
          final r = await _run(() => sb.from('messages').insert({'conv_id': int.parse(seg[2]), 'sender_id': uid, 'text': b!['text'] ?? '', if (b['image'] != null) 'image': b['image']}).select().single());
          return (await enrich([r])).first;
        }
        break;
      case 'groups':
        if (seg.length == 2) {
          final id = await rpc('create_group', {'p_name': b!['name'], 'p_description': b['description'] ?? '', 'p_kind': b['kind']});
          return (await conv(id)) ?? {'id': id, 'type': 'group', 'name': b['name'], 'kind': b['kind']};
        }
        final cid = int.parse(seg[2]);
        if (seg[3] == 'join') { await rpc('join_group', {'p_cid': cid}); return (await conv(cid)); }
        if (seg[3] == 'leave') { await rpc('leave_group', {'p_cid': cid}); return {}; }
        break;
      case 'blocks':
        await _run(() => sb.from('blocks').insert({'blocker_id': uid, 'blocked_id': seg[2]}));
        return {};
      case 'reports':
        await rpc('create_report', {'p_type': b!['type'], 'p_id': '${b['id']}', 'p_reason': b['reason']});
        return {};
    }
    throw ApiError('error');
  }

  Future<dynamic> patch(String path, Map<String, dynamic> b) async {
    await _run(() => sb.from('profiles').update({'name': b['name'], 'bio': b['bio'], 'city': b['city'], 'school': b['school']}).eq('id', uid!));
    return me();
  }

  Future<dynamic> delete(String path) async {
    final seg = Uri.parse(path).pathSegments;
    if (seg[1] == 'blocks') {
      await _run(() => sb.from('blocks').delete().eq('blocker_id', uid!).eq('blocked_id', seg[2]));
      return {};
    }
    if (seg[1] == 'groups') {
      await rpc('remove_member', {'p_cid': int.parse(seg[2]), 'p_uid': seg[4]});
      return {};
    }
    throw ApiError('error');
  }

  Future<dynamic> upload(String path, XFile f, {Map<String, String>? fields}) async {
    final seg = Uri.parse(path).pathSegments;
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final ext = f.name.toLowerCase().endsWith('.png') ? 'png' : 'jpg';
    if (seg[1] == 'me') {
      final p = await _upload('avatars', '$uid/avatar_$stamp.$ext', f);
      await _run(() => sb.from('profiles').update({'photo': p}).eq('id', uid!));
      return me();
    }
    if (seg[1] == 'groups' && seg.length > 3 && seg[3] == 'photo') {
      final cid = int.parse(seg[2]);
      final p = await _upload('avatars', '$uid/group_${cid}_$stamp.$ext', f);
      await updateGroup(cid, photo: p);
      return await groupInfo(cid);
    }
    final cid = seg[2];
    final p = await _upload('chat', '$cid/${uid}_$stamp.$ext', f);
    return post(path, {'text': fields?['text'] ?? '', 'image': p});
  }
  Future<int> aiNewConversation() async => ((await rpc('ai_new_conversation')) as num).toInt();

  Future<void> aiDeleteConversation(int id) async { await sb.from('ai_conversations').delete().eq('id', id); }

  Future<void> reportAiAnswer(int convId, int msgId, String reason) async {
    await rpc('report_ai_message', {'p_conversation': convId, 'p_message': msgId, 'p_reason': reason});
  }

  Future<XFile?> pickImage() => ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1400, imageQuality: 70);

  Future<String> setUsername(String u) async => '${await rpc('set_username', {'p_username': u})}';

  /// Says whether the handle is free before the user commits to it.
  Future<Map<String, dynamic>> usernameAvailable(String u) async =>
      Map<String, dynamic>.from(await rpc('username_available', {'p_username': u}) as Map);

  /// تغيير الإيميل بيتم بتأكيد: سوبابيز بتبعت رسالة على الإيميل القديم
  /// والجديد، والتغيير مبيحصلش غير لما التأكيد يتم. الرابط بيرجع للتطبيق.
  Future<Map<String, dynamic>> emailChange(String action, Map<String, dynamic> body) async {
    try {
      final res = await sb.functions.invoke('email-change', body: {'action': action, ...body});
      final d = res.data;
      if (d is Map) return Map<String, dynamic>.from(d);
      return {'ok': false, 'reason': 'error'};
    } on TimeoutException {
      return {'ok': false, 'reason': 'server_down'};
    } catch (e) {
      try {
        final d = (e as dynamic).details;
        if (d is Map) {
          final m = Map<String, dynamic>.from(d);
          if (m['ok'] != true) return m;
        }
      } catch (_) {}
      final err = await _wrapAsync(e);
      return {'ok': false, 'reason': err.code};
    }
  }

  /// بيطلب تغيير الإيميل: الرسالة بتروح على الإيميل القديم، ومفيش أي تغيير
  /// بيحصل غير لما صاحب الحساب يفتح رابط التأكيد.
  Future<void> requestEmailChange(String e) async {
    final r = await emailChange('request', {'email': e});
    if (r['ok'] != true) throw ApiError('${r['reason'] ?? 'error'}');
  }

  /// بيرجّع 'ok' أو سبب الفشل عشان الشاشة تقول للمستخدم يعمل إيه بالظبط.
  Future<String> confirmEmailChange(String token) async {
    final r = await emailChange('confirm', {'token': token});
    if (r['ok'] == true) {
      // التأكيد بقى على خطوتين: لينك الإيميل القديم، وبعدها لينك على الجديد.
      if ('${r['step'] ?? ''}' == 'verify_new') return 'verify_new';
      return 'ok';
    }
    return '${r['reason'] ?? 'error'}';
  }

  /// The password-reset function answers 200 for expected failures, but a
  /// misconfigured mailer comes back as a non-2xx, so read the body from the
  /// exception too.
  Future<Map<String, dynamic>> pwReset(String action, Map<String, dynamic> body) async {
    try {
      final res = await sb.functions.invoke('password-reset', body: {'action': action, ...body})
          .timeout(const Duration(seconds: 25));
      final d = res.data;
      if (d is Map) return Map<String, dynamic>.from(d);
      return {'ok': false, 'reason': 'error'};
    } on TimeoutException {
      return {'ok': false, 'reason': 'server_down'};
    } catch (e) {
      try {
        final d = (e as dynamic).details;
        if (d is Map) {
          final m = Map<String, dynamic>.from(d);
          if (m['ok'] != true) return m;
        }
      } catch (_) {}
      final err = await _wrapAsync(e);
      return {'ok': false, 'reason': err.code};
    }
  }

  Future<String> friendRequest(String id) async => '${await rpc('friend_request', {'p_user': id})}';

  Future<String> friendRespond(int id, bool accept) async => '${await rpc('friend_respond', {'p_id': id, 'p_accept': accept})}';

  Future<void> friendRemove(String id) async { await rpc('friend_remove', {'p_user': id}); }

  Future<int> startDm(String id) async => ((await rpc('get_or_create_dm', {'p_other': id})) as num).toInt();



  Future<void> registerDevice(String token, [String platform = 'android']) async {
    await rpc('register_device', {'p_token': token, 'p_platform': platform}).timeout(const Duration(seconds: 5));
  }

  Future<void> unregisterDevice(String token) async {
    await rpc('unregister_device', {'p_token': token});
  }


  Future<Map<String, dynamic>> studyStats() async => Map<String, dynamic>.from((await rpc('study_stats')) as Map);

  Future<Map<String, dynamic>> studyRankWeek() async =>
      Map<String, dynamic>.from((await rpc('study_rank_week')) as Map);
  Future<dynamic> studyStart() => rpc('study_start');
  Future<dynamic> studyStop() => rpc('study_stop');
  Future<Map<String, dynamic>> studyHeartbeat() async =>
      Map<String, dynamic>.from((await rpc('study_heartbeat')) as Map);

  /// ترتيب الأسبوع بساعات المذاكرة الحقيقية. scope: all | city | school
  Future<Map<String, dynamic>> studyLeaderboard(String scope) async =>
      Map<String, dynamic>.from((await rpc('study_leaderboard', {'p_scope': scope})) as Map);

  /// بيثبت إحالة الحساب ده لو جاي بكود عضو، ويدي صاحب الكود 100 نقطة مرة واحدة.
  Future<Map<String, dynamic>> referralSettle() async =>
      Map<String, dynamic>.from((await rpc('referral_settle')) as Map);

  // ---- غرف المذاكرة
  Future<List<Map<String, dynamic>>> studyRooms() async {
    final r = await rpc('study_rooms_list');
    return ((r as List?) ?? const []).map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  Future<Map<String, dynamic>> studyRoomDetail(int room) async =>
      Map<String, dynamic>.from((await rpc('study_room_detail', {'p_room': room})) as Map);

  Future<Map<String, dynamic>> studyRoomCreate(String name, String subject,
          {String visibility = 'public', int goalMinutes = 600}) async =>
      Map<String, dynamic>.from((await rpc('study_room_create', {
        'p_name': name, 'p_subject': subject,
        'p_visibility': visibility, 'p_goal_minutes': goalMinutes})) as Map);

  Future<Map<String, dynamic>> studyRoomJoinCode(String code) async =>
      Map<String, dynamic>.from((await rpc('study_room_join_code', {'p_code': code})) as Map);

  Future<Map<String, dynamic>> studyRoomFocus(int room, bool on) async =>
      Map<String, dynamic>.from((await rpc('study_room_focus', {'p_room': room, 'p_on': on})) as Map);

  Future<Map<String, dynamic>> studyRoomNoteAdd(int room, String body) async =>
      Map<String, dynamic>.from((await rpc('study_room_note_add', {'p_room': room, 'p_body': body})) as Map);

  Future<List<Map<String, dynamic>>> studyRoomVoiceList(int room) async {
    final r = await rpc('study_room_voice_list', {'p_room': room}) as List;
    return r.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  Future<void> sendRoomVoice(int room, VoiceDraft draft) async {
    final ext = draft.mime.contains('webm') ? 'webm' : 'm4a';
    final path = '$room/${uid!}_voice_${draft.id}.$ext';
    final bytes = draft.bytes ?? await File(draft.path).readAsBytes();
    if (bytes.isEmpty || bytes.length > voiceNoteMaxBytes || draft.durationMs < 300 || draft.durationMs > voiceNoteMaxMs) {
      throw ApiError('voice_note_too_large');
    }
    try {
      await sb.storage.from('room-voice').uploadBinary(path, bytes, fileOptions: FileOptions(contentType: draft.mime));
    } on StorageException catch (e) {
      if (e.statusCode != '409' && !e.message.toLowerCase().contains('already exists')) rethrow;
    }
    await rpc('study_room_voice_add', {'p_room': room, 'p_id': draft.id, 'p_ms': draft.durationMs, 'p_levels': draft.levels});
  }

  Future<Map<String, dynamic>> studyRoomJoin(int room) async =>
      Map<String, dynamic>.from((await rpc('study_room_join', {'p_room': room})) as Map);

  Future<Map<String, dynamic>> studyRoomPing(int room) async =>
      Map<String, dynamic>.from((await rpc('study_room_ping', {'p_room': room})) as Map);

  Future<void> studyRoomLeave(int room) async => rpc('study_room_leave', {'p_room': room});

  /// حذف الغرفة — لصاحبها بس، والسيرفر بيرفض أي حد تاني.
  Future<void> studyRoomDelete(int room) async => rpc('study_room_delete', {'p_room': room});



  Future<List<Map<String, dynamic>>> pitches({String q = '', String? city, String? type, int? maxPrice, String? date}) async {
    final r = await rpc('list_pitches', {'p_q': q, 'p_city': city, 'p_type': type, 'p_max_price': maxPrice, 'p_date': date}) as List;
    return r.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }



  /// كاش ٦٠ ثانية لملخص الرئيسية: الشاشة بتتفتح كتير، والاستعلام أغلى واحد.
  Map<String, dynamic>? _homeCache;
  DateTime? _homeCacheAt;


  Future<String> uploadStatusImage(XFile f) async {
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final ext = f.path.split('.').last.toLowerCase();
    return _upload('posts', '$uid/status_${stamp}_${f.name.hashCode.abs()}.$ext', f);
  }

  Future<Map<String, dynamic>> homeSummary({bool force = false}) async {
    final now = DateTime.now();
    final at = _homeCacheAt;
    if (!force && _homeCache != null && at != null && now.difference(at) < const Duration(seconds: 60)) {
      return _homeCache!;
    }
    final v = Map<String, dynamic>.from((await rpc('home_summary')) as Map);
    _homeCache = v;
    _homeCacheAt = now;
    return v;
  }

  Future<List<Map<String, dynamic>>> events({String type = '', String area = '', String q = '', bool includePast = false}) async {
    final r = await rpc('list_events', {'p_type': type.isEmpty ? null : type, 'p_area': area.isEmpty ? null : area, 'p_q': q, 'p_include_past': includePast}) as List;
    return r.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  Future<Map<String, dynamic>> eventDetail(int id) async => Map<String, dynamic>.from((await rpc('event_detail', {'p_id': id})) as Map);

  Future<List<Map<String, dynamic>>> myEvents() async {
    final r = await rpc('my_events') as List;
    return r.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  Future<String> registerEvent(int id) async => '${await rpc('register_event', {'p_id': id})}';

  Future<void> unregisterEvent(int id) => rpc('unregister_event', {'p_id': id});

  Future<dynamic> eventBracket(int id) => rpc('event_bracket', {'p_event': id});

  Future<int> eventChatSend(int id, String body) async => ((await rpc('event_chat_send', {'p_event': id, 'p_body': body})) as num).toInt();

  Future<List<Map<String, dynamic>>> eventChatList(int id) async {
    final r = await rpc('event_chat_list', {'p_event': id, 'p_before': null}) as List;
    return r.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  Future<List<Map<String, dynamic>>> myNotifications() async {
    final r = await rpc('my_notifications', {'p_limit': 50}) as List;
    return r.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  Future<void> notifRead(int id) => rpc('notif_read', {'p_id': id});

  Future<void> notifReadAll() => rpc('notif_read_all');

  Future<void> notifClear() => rpc('notif_clear');

  Future<void> notifDelete(int id) => rpc('notif_delete', {'p_id': id});

  Future<int> notifUnread() async => ((await rpc('notif_unread')) as num).toInt();

  Future<Map<String, dynamic>> myInvite() async => Map<String, dynamic>.from((await rpc('my_invite')) as Map);

  Future<Map<String, dynamic>> myPlus() async => Map<String, dynamic>.from((await rpc('my_plus')) as Map);

  Future<Map<String, dynamic>> plusPlanLimits() async =>
      Map<String, dynamic>.from((await rpc('plus_plan_limits')) as Map? ?? const {});

  Future<Map<String, dynamic>> plusTrialStatus() async =>
      Map<String, dynamic>.from((await rpc('plus_trial_status')) as Map);

  Future<void> startPlusTrial() async { await rpc('plus_trial_start'); }

  // ---- الاستحقاقات والإطارات
  Future<Map<String, dynamic>> myEntitlements() async =>
      Map<String, dynamic>.from((await rpc('my_entitlements')) as Map);

  Future<Map<String, dynamic>> setFrame(String? frame) async =>
      Map<String, dynamic>.from((await rpc('set_frame', {'p_frame': frame})) as Map);

  // ---- إدارة البلص والنقط (super_admin)
  Future<List<Map<String, dynamic>>> adminPlusRequests({String status = 'pending'}) async {
    final r = await rpc('admin_plus_requests', {'p_status': status});
    return (r as List? ?? const []).map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  Future<void> adminPlusReview(int id, String action, [String? note]) =>
      rpc('admin_plus_review', {'p_id': id, 'p_action': action, 'p_note': note});

  Future<int> adminAdjustPoints(String userId, int delta, String reason) async =>
      ((await rpc('admin_adjust_points', {'p_id': userId, 'p_delta': delta, 'p_reason': reason})) as num).toInt();

  Future<Map<String, dynamic>> adminUserDetail(String userId) async =>
      Map<String, dynamic>.from((await rpc('admin_user_detail', {'p_id': userId})) as Map);

  // ---- المتجر بالنقاط
  /// المتجر بلغة التطبيق: أسماء ووصف المنتجات بتختار العربي أو الإنجليزي على السيرفر.
  Future<Map<String, dynamic>> storeList({String? lang}) async =>
      Map<String, dynamic>.from((await rpc('store_list', {'p_lang': lang ?? 'ar'})) as Map);
  Future<Map<String, dynamic>> storeMyPoints() async =>
      Map<String, dynamic>.from((await rpc('store_my_points')) as Map);
  Future<Map<String, dynamic>> storeAward(String kind) async =>
      Map<String, dynamic>.from((await rpc('store_award', {'p_kind': kind})) as Map);
  Future<Map<String, dynamic>> storeBuy(int productId) async =>
      Map<String, dynamic>.from((await rpc('store_buy', {'p_product': productId})) as Map);
  Future<List<dynamic>> storeMyOrders() async =>
      ((await rpc('store_my_orders')) as List?) ?? const [];
  Future<Map<String, dynamic>> adminStoreProducts() async =>
      Map<String, dynamic>.from((await rpc('admin_store_products')) as Map);
  Future<Map<String, dynamic>> adminStoreSave(Map<String, dynamic> p) async =>
      Map<String, dynamic>.from((await rpc('admin_store_save', p)) as Map);
  Future<Map<String, dynamic>> adminStoreDelete(int id) async =>
      Map<String, dynamic>.from((await rpc('admin_store_delete', {'p_id': id})) as Map);

  Future<Map<String, dynamic>> adminSetPlan(String userId, String plan, [int days = 30]) async =>
      Map<String, dynamic>.from((await rpc('admin_set_plan', {'p_user': userId, 'p_plan': plan, 'p_days': days})) as Map);

  Future<List<Map<String, dynamic>>> adminListUsers(String q) async {
    final r = await rpc('admin_list_users', {'p_q': q});
    return (r as List? ?? const []).map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  Future<void> plusSubmit(String kind, String method, String ref, [String? proof]) =>
      rpc('plus_submit', {'p_kind': kind, 'p_method': method, 'p_ref': ref, 'p_proof': proof});

  Future<List<Map<String, dynamic>>> searchPeople(String q) async {
    final r = await rpc('search_users', {'p_q': q}) as List;
    return r.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }


  Future<List<Map<String, dynamic>>> needPosts({String? area, String? date, String q = '', bool onlyFree = true}) async {
    final r = await rpc('list_need_posts', {'p_area': area, 'p_date': date, 'p_q': q, 'p_only_free': onlyFree}) as List;
    return r.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  Future<Map<String, dynamic>> needDetail(int id) async => Map<String, dynamic>.from((await rpc('need_post_detail', {'p_id': id})) as Map);

  Future<int> createNeedPost(Map<String, dynamic> body) async => ((await rpc('create_need_post', {'p': body})) as num).toInt();

  Future<void> respondNeed(int req, bool accept) => rpc('respond_need_request', {'p_req': req, 'p_accept': accept});

  Future<void> closeNeed(int id) => rpc('close_need_post', {'p_id': id});

  Future<void> leaveNeed(int post) => rpc('leave_need', {'p_post': post});

  Future<void> requestJoin(int post, [String message = '']) => rpc('request_join', {'p_post': post, 'p_message': message});

  Future<List<Map<String, dynamic>>> myNeedRequests() async {
    final r = await rpc('my_need_requests') as List;
    return r.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  Future<List<Map<String, dynamic>>> challenges() async {
    final r = await rpc('list_study_challenges') as List;
    return r.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  Future<List<Map<String, dynamic>>> myChallenges() async {
    final r = await rpc('my_challenges') as List;
    return r.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  Future<void> joinChallenge(int id) => rpc('join_challenge', {'p_id': id});

  Future<void> leaveChallenge(int id) => rpc('leave_challenge', {'p_id': id});

  Future<Map<String, dynamic>> challengeDetail(int id) async => Map<String, dynamic>.from((await rpc('study_challenge_detail', {'p_id': id})) as Map);





  Future<List<Map<String, dynamic>>> estUnits() async {
    final r = await rpc('est_units') as List;
    return r.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }


  Future<Map<String, dynamic>> aiStatus() async => Map<String, dynamic>.from((await rpc('ai_my_status')) as Map);

  /// ai_history returns {conversation_id, history}. Reading it as a List threw,
  /// and the AI screen swallowed the error, so answers never showed up.
  Future<List<Map<String, dynamic>>> aiMessages(int conv) async {
    final r = await rpc('ai_history', {'p_user': uid, 'p_conv': conv});
    final h = r is Map ? r['history'] : (r is List ? r : null);
    if (h is! List) return [];
    return h.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  // ---- شات البلاغات (شات مستقل عن المساعد)
  Future<int> supportConversation() async =>
      ((await rpc('ai_support_conversation', {'p_user': uid})) as num).toInt();

  /// بيسجل البلاغ ويحفظ رسالة العضو في شات البلاغات، ويرجع {conversation_id, report_id}.
  Future<Map<String, dynamic>> supportSend(String text, {String? image}) async =>
      Map<String, dynamic>.from((await rpc('support_file_report', {'p_text': text, 'p_image': image})) as Map);

  /// صورة البلاغ بتترفع في نفس مخزن الشات الخاص، وبترجع المسار.
  Future<String> uploadSupportImage(XFile f) async {
    final n = f.name.toLowerCase();
    final ext = n.endsWith('.png') ? 'png' : n.endsWith('.webp') ? 'webp' : 'jpg';
    final path = '${uid ?? 'anon'}/${DateTime.now().millisecondsSinceEpoch}.$ext';
    return _upload('reports', path, f);
  }

  Future<List<Map<String, dynamic>>> aiConversations() async {
    final r = await sb.from('ai_conversations').select('id, title, updated_at').order('updated_at', ascending: false).limit(60);
    return (r as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  // ---- صوت غرف المذاكرة (LiveKit)
  Future<Map<String, dynamic>> voiceConfig() async =>
      Map<String, dynamic>.from((await rpc('voice_config')) as Map);

  /// توكن المكالمة بيطلع من السيرفر بالسر، ومش بيوصل للتطبيق أبداً.
  Future<Map<String, dynamic>> voiceToken(int room) async {
    try {
      final res = await sb.functions.invoke('voice-token', body: {'room': room});
      final d = res.data;
      if (d is Map) return Map<String, dynamic>.from(d);
      return {'error': 'bad_response'};
    } on FunctionException catch (e) {
      // السيرفر بيرجع سبب واضح (plan_required, not_member, voice_off...)، بنقريه من غير ما نضيّعه.
      final d = e.details;
      if (d is Map && d['error'] != null) return {'error': '${d['error']}', 'status': e.status};
      return {'error': 'server_error', 'status': e.status};
    } catch (e) {
      return {'error': 'network'};
    }
  }

  Future<Map<String, dynamic>> aiSend({int? conversationId, required String message, String? pdfBase64, String? imageDataUrl, List<Map<String, dynamic>>? attachments}) async {
    try {
      final res = await sb.functions.invoke('ai-chat', body: {
        if (conversationId != null && conversationId > 0) 'conversation_id': conversationId,
        'message': message,
        if (pdfBase64 != null) 'pdf': pdfBase64,
        if (imageDataUrl != null) 'image': imageDataUrl,
        if (attachments != null && attachments.isNotEmpty) 'attachments': attachments,
      });
      final d = res.data;
      if (d is Map) return Map<String, dynamic>.from(d);
      return {'ok': false};
    } catch (e) {
      return {'ok': false, 'error': '$e'};
    }
  }

  /// Streams the answer as it is written so the text appears while it is made.
  /// Retries once when the function is still booting (503) and falls back to a
  /// plain send if the stream never starts.
  Future<Map<String, dynamic>> aiSendStream({
    int? conversationId,
    required String message,
    String? pdfBase64,
    String? imageDataUrl,
    List<Map<String, dynamic>>? attachments,
    http.Client? client,
    String? memory,
    void Function(String delta)? onDelta,
    void Function(String chunk)? onReasoning,
    void Function()? onReasoningReset,
    bool Function()? isStopped,
  }) async {
    final token = sb.auth.currentSession?.accessToken;
    if (token == null) return {'ok': false, 'error': 'unauthorized'};
    final body = jsonEncode({
      if (conversationId != null && conversationId > 0) 'conversation_id': conversationId,
      if (memory != null && memory.trim().isNotEmpty) 'memory': memory,
      'message': message,
      if (pdfBase64 != null) 'pdf': pdfBase64,
      if (imageDataUrl != null) 'image': imageDataUrl,
      if (attachments != null && attachments.isNotEmpty) 'attachments': attachments,
      'stream': true,
    });
    for (var attempt = 0; attempt < 2; attempt++) {
      final c = client ?? http.Client();
      try {
        final req = http.Request('POST', Uri.parse('$kSupabaseUrl/functions/v1/ai-chat'));
        req.headers['Content-Type'] = 'application/json';
        req.headers['apikey'] = kSupabaseKey;
        req.headers['Authorization'] = 'Bearer $token';
        req.body = body;
        final res = await c.send(req);
        if (res.statusCode != 200) {
          await res.stream.drain<void>();
          c.close();
          if (res.statusCode == 503 && attempt == 0) {
            await Future<void>.delayed(const Duration(milliseconds: 900));
            continue;
          }
          return {'ok': false, 'error': 'http_${res.statusCode}'};
        }
        final acc = StringBuffer();
        final whole = StringBuffer();
        var buf = '';
        Map<String, dynamic>? finalMsg;
        await for (final chunk in res.stream.transform(utf8.decoder)) {
          whole.write(chunk);
          buf += chunk;
          var idx = buf.indexOf('\n\n');
          while (idx >= 0) {
            final ev = buf.substring(0, idx).trim();
            buf = buf.substring(idx + 2);
            idx = buf.indexOf('\n\n');
            if (!ev.startsWith('data:')) continue;
            Map<String, dynamic> d;
            try {
              d = jsonDecode(ev.substring(5).trim()) as Map<String, dynamic>;
            } catch (_) {
              continue;
            }
            final reasoning = d['reasoning'];
            if (reasoning is String) {
              onReasoning?.call(reasoning);
              continue;
            }
            if (d['reasoning_reset'] == true) {
              onReasoningReset?.call();
              continue;
            }
            final delta = d['delta'];
            if (delta is String) {
              acc.write(delta);
              onDelta?.call(delta);
            } else if (d.containsKey('ok')) {
              finalMsg = d;
            }
          }
        }
        c.close();
        final f = finalMsg;
        final text = acc.toString();
        if (f == null) {
          // لو السيرفر رد JSON عادي مش stream، بنقراه بدل ما نقول مفيش اتصال
          final plain = whole.toString().trim();
          if (plain.startsWith('{')) {
            try {
              final d = jsonDecode(plain) as Map<String, dynamic>;
              if (d.containsKey('ok')) return d;
            } catch (_) {}
          }
          if (text.trim().isEmpty) return {'ok': false, 'error': 'network'};
          return {'ok': true, 'answer': text, 'conversation_id': conversationId};
        }
        if (f['ok'] != true) return Map<String, dynamic>.from(f);
        final sent = f['answer'];
        return {...f, 'answer': (sent is String && sent.trim().isNotEmpty) ? sent : text};
      } catch (e) {
        c.close();
        // قطع الاتصال مش وقف من المستخدم: لو هو اللي وقف الشاشة بتعرف، غير كده
        // الرسالة لازم تظهر «مفيش اتصال» وتاخد محاولة تانية قبل ما تضيع.
        if (isStopped?.call() == true) return {'ok': false, 'error': 'stopped'};
        if (attempt == 1) return {'ok': false, 'error': 'network'};
        await Future<void>.delayed(const Duration(milliseconds: 800));
        client = null; // المحاولة التانية بـ client جديد، لأن القديم اتقفل
      }
    }
    return {'ok': false, 'error': 'network'};
  }

  Future<void> adminGenerateBracket(int event) => rpc('admin_event_bracket_generate', {'p_event': event});

  Future<void> adminMatchResult(int match, int a, int b) => rpc('admin_event_match_result', {'p_match': match, 'p_a': a, 'p_b': b});


  Future<Map<String, dynamic>> myPersona() async => Map<String, dynamic>.from((await rpc('ai_my_persona')) as Map);

  Future<List<Map<String, dynamic>>> personaList() async {
    final r = await rpc('ai_persona_list') as List;
    return r.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  Future<Map<String, dynamic>> setPersona(String preset, [String? body]) async =>
      Map<String, dynamic>.from((await rpc('ai_set_persona', {'p_preset': preset, 'p_body': body})) as Map);

  Future<Map<String, dynamic>> resetPersona() async => Map<String, dynamic>.from((await rpc('ai_reset_persona')) as Map);

  Future<({String name, Uint8List bytes})?> pickPdf() async {
    final r = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: ['pdf']);
    if (r.isEmpty) return null;
    final f = r.first;
    final p = f.path;
    if (p == null) return null;
    return (name: f.name, bytes: await File(p).readAsBytes());
  }




  Future<String> myUsername() async {
    final r = await sb.from('profiles').select('username').eq('id', uid!).maybeSingle();
    return (r?['username'] ?? '') as String;
  }

  Future<List<Map<String, dynamic>>> myFriends() async {
    final r = await rpc('my_friends') as List;
    return r.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  Future<List<Map<String, dynamic>>> friendRequests() async {
    final r = await rpc('friend_requests') as List;
    return r.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  /// امتدادات مسموحة لإثبات الدفع، وحد أقصى للحجم — قبل كده كان أي ملف بأي
  /// امتداد بيترفع من غير أي حد.
  static const _proofExts = {'jpg', 'jpeg', 'png', 'webp', 'pdf'};

  Future<String> uploadProof(XFile f) async {
    final ext = f.path.split('.').last.toLowerCase();
    if (!_proofExts.contains(ext)) throw ApiError('bad_file');
    final size = await f.length();
    if (size > 8 * 1024 * 1024) throw ApiError('file_too_big');
    final path = '$uid/${DateTime.now().millisecondsSinceEpoch}.$ext';
    await sb.storage.from('proofs').upload(path, File(f.path));
    return path;
  }

  void sendTyping(int cid) {
    try {
      sb.channel('typing:$cid').sendBroadcastMessage(event: 'typing', payload: {'uid': uid, 'cid': cid});
    } catch (_) {}
  }


  /// نوع الجروب في السيرفر: منطقة / جامعة / اهتمام. شاشة الإنشاء بتسأل عن
  /// عام ولا مقفول بس، فبنبعت النوع الافتراضي وبنحدد العام من p_public.
  Future<int> createGroup2(String name, String description, bool isPublic) async =>
      ((await rpc('create_group', {
        'p_name': name,
        'p_description': description,
        'p_kind': 'interest',
        'p_public': isPublic,
      })) as num).toInt();

  Future<int> adminPendingMentors() async => (((await rpc('admin_pending_mentors')) as Map)['pending'] as num).toInt();



  Future<void> markRead(int cid) async { await rpc('mark_read', {'p_cid': cid}); }

  /// آخر رسالة كل عضو وصلها في المحادثة، عشان علامة القراءة تبقى حقيقية.
  Future<List<Map<String, dynamic>>> convMembers(int cid) async {
    final r = await sb.from('members').select('user_id,last_read_id').eq('conv_id', cid);
    return (r as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  Future<List<Map<String, dynamic>>> messages(int convId, {int? before, int limit = 40}) async {
    var q = sb.from('messages')
        .select('*, sender:profiles!sender_id(name, username, plan, verified, verified_kind), message_reactions(emoji, user_id)')
        .eq('conv_id', convId).eq('deleted', false);
    if (before != null) q = q.lt('id', before);
    List<dynamic> r;
    try {
      r = await q.order('id', ascending: false).limit(limit) as List;
    } catch (_) {
      // لو العلاقة مع message_reactions مش متاحة لأي سبب، الشات مايقفش: نجيب الرسايل لوحدها.
      final plain = sb.from('messages')
          .select('*, sender:profiles!sender_id(name, username, plan, verified, verified_kind)')
          .eq('conv_id', convId).eq('deleted', false);
      final q2 = before != null ? plain.lt('id', before) : plain;
      r = await q2.order('id', ascending: false).limit(limit) as List;
    }
    final list = r.map((e) {
      final m = Map<String, dynamic>.from(e as Map);
      final snd = m['sender'];
      if (snd is Map) { m['sender_plan'] = '${snd['plan'] ?? 'free'}'; m['sender_verified'] = _vkind(snd); }
      final raw = m['message_reactions'];
      m['rx'] = rxCounts(raw);
      m['my_rx'] = rxMine(raw, uid);
      return m;
    }).toList();
    return list.reversed.toList();
  }

  /// رياكشن واحد لكل مستخدم لكل رسالة: نفس الإيموجي تاني = شيل، غيره = بدّل.
  Future<void> toggleReaction(int messageId, String emoji) async {
    final u = uid;
    if (u == null) return;
    final rows = await _run(() => sb.from('message_reactions').select('emoji').eq('message_id', messageId).eq('user_id', u));
    final cur = (rows as List).isNotEmpty ? '${(rows.first as Map)['emoji']}' : null;
    if (cur != null) {
      // شيل الرياكشن القديم الأول، عشان مفيش صلاحية UPDATE على الجدول أصلاً.
      await _run(() => sb.from('message_reactions').delete().eq('message_id', messageId).eq('user_id', u));
    }
    if (cur == emoji) return;
    await _run(() => sb.from('message_reactions').insert({'message_id': messageId, 'user_id': u, 'emoji': emoji}));
  }

  /// نوع الملف اللي بيتبعت للبكت. أي امتداد مش معروف بيتبعت كـ octet-stream.
  static String mimeFor(String name) {
    final n = name.toLowerCase();
    final ext = n.contains('.') ? n.split('.').last : '';
    const map = {
      'jpg': 'image/jpeg', 'jpeg': 'image/jpeg', 'png': 'image/png', 'webp': 'image/webp', 'gif': 'image/gif',
      'pdf': 'application/pdf',
      'doc': 'application/msword',
      'docx': 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
      'xls': 'application/vnd.ms-excel',
      'xlsx': 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      'ppt': 'application/vnd.ms-powerpoint',
      'pptx': 'application/vnd.openxmlformats-officedocument.presentationml.presentation',
      'txt': 'text/plain', 'csv': 'text/csv',
      'zip': 'application/zip', 'rar': 'application/x-rar-compressed',
      'mp3': 'audio/mpeg', 'm4a': 'audio/mp4', 'aac': 'audio/aac', 'ogg': 'audio/ogg', 'wav': 'audio/wav',
      'mp4': 'video/mp4', 'mov': 'video/quicktime',
    };
    return map[ext] ?? 'application/octet-stream';
  }

  Future<Map<String, dynamic>> sendMessage(int convId, String text, {XFile? image, XFile? file, int? replyTo, Map<String, dynamic>? payload, void Function(double)? onProgress}) async {
    String? path;
    if (image != null) {
      final ext = image.path.split('.').last;
      path = await _upload('chat', '$convId/${uid}_${DateTime.now().millisecondsSinceEpoch}.$ext', image, onProgress: onProgress);
    }
    // ملف: بيتخزن بمفتاح خاص بيه، والاسم الأصلي والحجم بيتحفظوا على الرسالة نفسها.
    String? fpath, fname;
    int? fsize;
    if (file != null) {
      fname = file.name;
      fsize = await file.length();
      final ext = fname.contains('.') ? fname.split('.').last.toLowerCase() : 'bin';
      fpath = '$convId/${uid}_${DateTime.now().millisecondsSinceEpoch}.$ext';
      final bytes = await file.readAsBytes();
      await _run(() => sb.storage.from('chat').uploadBinary(fpath!, bytes,
          fileOptions: FileOptions(contentType: mimeFor(fname!), upsert: true)));
    }
    final row = await _withRetry(() => sb.from('messages').insert({
      'conv_id': convId,
      'sender_id': uid,
      'text': text,
      if (path != null) 'image': path,
      if (fpath != null) 'file_path': fpath,
      if (fname != null) 'file_name': fname,
      if (fsize != null) 'file_size': fsize,
      if (replyTo != null) 'reply_to': replyTo,
      if (payload != null) 'payload': payload,
    }).select().single());
    return Map<String, dynamic>.from(row);
  }

  Future<Map<String, dynamic>> sendVoiceNote(int cid, VoiceDraft draft) async {
    final sender = uid!;
    final bytes = draft.bytes ?? await File(draft.path).readAsBytes();
    if (bytes.isEmpty || bytes.length > voiceNoteMaxBytes || draft.durationMs < 300 || draft.durationMs > voiceNoteMaxMs) {
      throw ApiError('voice_note_too_large');
    }
    final ext = draft.mime.contains('webm') ? 'webm' : 'm4a';
    final path = '$cid/${sender}_voice_${draft.id}.$ext';
    final existing = await sb.from('messages').select().eq('sender_id', sender).eq('voice_id', draft.id).maybeSingle();
    if (existing != null) return Map<String, dynamic>.from(existing);
    try {
      await sb.storage.from('chat').uploadBinary(path, bytes, fileOptions: FileOptions(contentType: draft.mime));
    } on StorageException catch (e) {
      final m = e.message.toLowerCase();
      if (e.statusCode != '409' && !m.contains('already exists')) {
        // سبب حقيقي بدل «حصل خطأ»: رفض صلاحيات، حجم، أو الشبكة قطعت.
        if (m.contains('row-level security') || e.statusCode == '403') {
          throw ApiError('voice_upload_denied');
        }
        if (m.contains('too large') || e.statusCode == '413') {
          throw ApiError('voice_note_too_large');
        }
        throw ApiError('voice_upload_failed');
      }
    }
    final row = await _run(() => sb.from('messages').insert({
      'conv_id': cid, 'sender_id': sender, 'text': '', 'file_path': path,
      'file_size': bytes.length, 'file_name': 'voice-note.$ext', 'voice_id': draft.id,
      'voice_ms': draft.durationMs, 'voice_levels': draft.levels,
      if (draft.replyTo != null) 'reply_to': draft.replyTo,
    }).select().single());
    return Map<String, dynamic>.from(row);
  }

  /// ستيكر: الرسالة بتشيل كود الستيكر بس، والسيرفر بيتشيك على الخطة قبل ما يقبلها.
  Future<Map<String, dynamic>> sendSticker(int convId, String code) async {
    final row = await sb.from('messages').insert({
      'conv_id': convId,
      'sender_id': uid,
      'text': '',
      'sticker': code,
    }).select().single();
    return Map<String, dynamic>.from(row);
  }

  /// إعادة توجيه رسالة لشات تاني: نص، أو صورة (بتتنسخ لمجلد الشات الجديد عشان اللي هناك يقدر يشوفها).
  Future<void> forwardMessage(int convId, Map<String, dynamic> m) async {
    await checkGroupSend(convId);
    final text = '${m['text'] ?? ''}';
    String? path;
    final src = m['image'];
    if (src != null && '$src'.isNotEmpty) {
      final bytes = await sb.storage.from('chat').download('$src');
      final ext = '$src'.contains('.') ? '$src'.split('.').last.toLowerCase() : 'jpg';
      path = '$convId/${uid}_${DateTime.now().millisecondsSinceEpoch}.$ext';
      final type = ext == 'png' ? 'image/png' : ext == 'webp' ? 'image/webp' : 'image/jpeg';
      await _run(() => sb.storage.from('chat').uploadBinary(path!, bytes, fileOptions: FileOptions(contentType: type, upsert: true)));
    }
    // الملف كمان بيتنسخ للشات الجديد، وإلا اللي هناك مش هيقدر ينزّله.
    String? fpath;
    final fsrc = m['file_path'];
    if (fsrc != null && '$fsrc'.isNotEmpty) {
      final bytes = await sb.storage.from('chat').download('$fsrc');
      final nm = '${m['file_name'] ?? 'ملف'}';
      final ext = nm.contains('.') ? nm.split('.').last.toLowerCase() : 'bin';
      fpath = '$convId/${uid}_${DateTime.now().millisecondsSinceEpoch}.$ext';
      await _run(() => sb.storage.from('chat').uploadBinary(fpath!, bytes,
          fileOptions: FileOptions(contentType: mimeFor(nm), upsert: true)));
    }
    await sb.from('messages').insert({
      'conv_id': convId,
      'sender_id': uid,
      'text': text,
      if (path != null) 'image': path,
      if (fpath != null) 'file_path': fpath,
      if (fpath != null) 'file_name': '${m['file_name'] ?? 'ملف'}',
      if (fpath != null) 'file_size': m['file_size'],
    });
  }

  Future<Map<String, dynamic>> setPhoto(XFile x) async {
    final ext = x.path.split('.').last;
    final p = await _upload('avatars', '$uid/${DateTime.now().millisecondsSinceEpoch}.$ext', x);
    final row = await sb.from('profiles').update({'photo': p}).eq('id', uid!).select().single();
    return Map<String, dynamic>.from(row);
  }

  Future<void> setGroupPhoto(int cid, XFile x) async {
    final ext = x.path.split('.').last;
    final p = await _upload('avatars', '$uid/group_${cid}_${DateTime.now().millisecondsSinceEpoch}.$ext', x);
    await updateGroup(cid, photo: p);
  }


  Future<void> removeMember(int cid, String userId) async { await rpc('remove_member', {'p_cid': cid, 'p_uid': userId}); }


  // ---- بوستات: مسح وتعديل (صاحب البوست بس، والسيرفر بيرفض غيره)
  Future<bool> deletePost(int id) async {
    try {
      final r = await rpc('delete_post', {'p_id': id});
      return r == true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> editPost(int id, String body, List<String> images) async {
    try {
      final r = await rpc('edit_post', {
        'p_id': id,
        'p_body': body,
        'p_images': images,
      });
      return r != null;
    } catch (_) {
      return false;
    }
  }

  /// بوستات أي شخص (لتبويب «بوستات» في بروفايله).
  Future<List<Map<String, dynamic>>> userPosts(String id, {int limit = 30}) async {
    try {
      final r = await rpc('user_posts', {'p_id': id, 'p_limit': limit});
      if (r is List) return r.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (_) {}
    return const [];
  }

  /// أرقام بروفايل أي شخص: نقط، تقييم، ماتشات، دقيقة.
  Future<Map<String, dynamic>> profileStats(String id) async {
    try {
      final r = await rpc('user_profile_stats', {'p_id': id});
      if (r is Map) return Map<String, dynamic>.from(r);
    } catch (_) {}
    return const {};
  }

  /// أصحاب أي شخص — تبويب «أصحاب» في بروفايله.
  Future<List<Map<String, dynamic>>> userFriends(String id) async {
    try {
      final r = await rpc('user_friends', {'p_id': id});
      if (r is List) return r.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (_) {}
    return const [];
  }

  Future<Map<String, dynamic>> userCard(String id) async {
    final r = await rpc('get_user', {'p_id': id}) as List;
    if (r.isEmpty) return {'id': id, 'name': '', 'bio': '', 'city': '', 'school': '', 'photo': null, 'blocked': false};
    return Map<String, dynamic>.from(r.first as Map);
  }


  /// عدد الأصحاب والأيام من السيرفر (مش موجودة في get_user).
  Future<Map<String, dynamic>> userCounts(String id) async {
    try {
      final r = await rpc('user_counts', {'p_id': id});
      if (r is List && r.isNotEmpty) return Map<String, dynamic>.from(r.first as Map);
    } catch (_) {}
    return const {};
  }

  /// إعلانات لوحة الأدمن بس — بوستات المستخدمين مش إعلانات ولا بتفتح بوب أب.
  Future<List<Map<String, dynamic>>> posts() async {
    final r = await sb
        .from('posts')
        .select()
        .eq('deleted', false)
        .eq('is_announcement', true)
        .order('created_at', ascending: false)
        .limit(50);
    return (r as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  // ---- درس جديد: رفع الدرس، الشرح، التصحيح، مكتبتي.
  Future<String> uploadLessonBytes(String name, Uint8List bytes) async {
    final ext = name.contains('.') ? name.split('.').last.toLowerCase() : 'bin';
    final path = '$uid/lesson_${DateTime.now().millisecondsSinceEpoch}.$ext';
    final mime = ext == 'pdf'
        ? 'application/pdf'
        : ext == 'png' ? 'image/png' : ext == 'webp' ? 'image/webp' : 'image/jpeg';
    await _run(() => sb.storage.from('lessons').uploadBinary(path, bytes,
        fileOptions: FileOptions(contentType: mime, upsert: true)));
    return path;
  }

  /// سبب مقروء لفشل الدرس: رسالة السيرفر الأول، وبعدها كود الخطأ.
  static String lessonFailText(Object? body) {
    final m = body is Map ? body : const {};
    final srv = '${m['message_ar'] ?? ''}'.trim();
    if (srv.isNotEmpty) return srv;
    switch ('${m['error'] ?? ''}') {
      case 'pdf_empty':
        return 'الملف صور مش نص ومقدرتش أطلع منه صفحة واضحة، جرّب تصوّر الدرس وتبعته صورة.';
      case 'pdf_read':
        return 'مقدرتش أفتح الـPDF، جرّب ملف تاني.';
      case 'too_large':
        return 'الملف كبير، ارفع جزء أصغر.';
      case 'download':
        return 'الملف مرفعش صح، جرّب ترفعه تاني.';
      case 'limit':
        return 'وصلت لحد رسايل النهاردة، الحد بيتجدد بكرة.';
      case 'model':
        return 'مقدرتش أشرح الدرس دلوقتي، جرّب تاني.';
      case 'no_provider':
        return 'المساعد مش متاح دلوقتي.';
    }
    return '';
  }

  Future<Map<String, dynamic>> lessonExplain({
    required String path, required String kind, required String title, int pageFrom = 1,
  }) async {
    var persona = '';
    try { persona = '${(await myPersona())['label'] ?? ''}'.trim(); } catch (_) {}
    Object? body;
    try {
      final res = await sb.functions.invoke('lesson', body: {
        'action': 'explain', 'bucket': 'lessons', 'path': path, 'title': title, 'persona': persona,
        'page_from': pageFrom, 'max_pages': 8,
      });
      body = res.data;
    } on FunctionException catch (e) {
      body = e.details;
    }
    final d = body;
    if (d is Map && d['ok'] == true && d['lesson'] is Map) {
      return Map<String, dynamic>.from(d['lesson'] as Map);
    }
    throw ApiError('lesson_failed', lessonFailText(d));
  }

  Future<Map<String, dynamic>> lessonGrade(int lessonId, List<Map<String, dynamic>> answers) async {
    Object? body;
    try {
      final res = await sb.functions.invoke('lesson', body: {
        'action': 'grade', 'lesson_id': lessonId, 'answers': answers,
      });
      body = res.data;
    } on FunctionException catch (e) {
      body = e.details;
    }
    final d = body;
    if (d is Map && d['ok'] == true) return Map<String, dynamic>.from(d);
    throw ApiError('lesson_failed', lessonFailText(d));
  }

  Future<void> lessonSave(int id) async {
    await _run(() => sb.from('lessons').update({'saved': true}).eq('id', id));
  }

  Future<List<Map<String, dynamic>>> myLessons() async {
    final r = await sb.from('lessons').select().eq('saved', true).order('created_at', ascending: false).limit(60);
    return (r as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  // ---- دايرتي: الفيد والبوستات. الشغل كله على RPCs، فالـRLS والقواعد في السيرفر.
  /// بوست واحد بكارت جاهز (للمشاركة في الشات ولشاشة البوست).
  Future<Map<String, dynamic>> postCard(int id) async {
    final r = await rpc('post_card', {'p_id': id});
    if (r is Map) return Map<String, dynamic>.from(r);
    if (r is List && r.isNotEmpty && r.first is Map) return Map<String, dynamic>.from(r.first as Map);
    return const {};
  }

  Future<List<Map<String, dynamic>>> feed({int limit = 50}) async {
    final r = await rpc('feed_posts', {'p_limit': limit}) as List;
    return r.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  /// صورة البوست بترفع على البكت public.posts وبترجع مسارها.
  Future<String> uploadPostImage(XFile f) async {
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final ext = f.path.split('.').last.toLowerCase();
    return _upload('posts', '$uid/post_${stamp}_${f.name.hashCode.abs()}.$ext', f);
  }

  Future<Map<String, dynamic>> createPost(String body, List<String> images) async =>
      Map<String, dynamic>.from(await rpc('create_post', {'p_body': body, 'p_images': images}) as Map);

  /// ريأكشن البوست: like / love / haha / wow / sad (نفس النوع تاني = إلغاء).
  Future<Map<String, dynamic>> setReaction(int id, String kind) async =>
      Map<String, dynamic>.from(
          await rpc('set_post_reaction', {'p_post': id, 'p_kind': kind}) as Map);

  Future<Map<String, dynamic>> togglePostLike(int id) async =>
      Map<String, dynamic>.from(await rpc('toggle_post_like', {'p_post': id}) as Map);

  Future<List<Map<String, dynamic>>> postComments(int id) async {
    final r = await rpc('post_comments_list', {'p_post': id}) as List;
    return r.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  /// تعليق جديد. لو [parent] متبعت، بيتحفظ كرد على التعليق ده وبيظهر تحته.
  Future<Map<String, dynamic>> addPostComment(int id, String body,
          {int? parent}) async =>
      Map<String, dynamic>.from(await rpc('add_post_comment', {
        'p_post': id,
        'p_body': body,
        if (parent != null) 'p_parent': parent,
      }) as Map);

  /// لايك التعليق: بيفتح/بيقفل ويرجّع العدد الجديد وحالة اللايك.
  Future<Map<String, dynamic>> toggleCommentLike(int id) async =>
      Map<String, dynamic>.from(
          await rpc('toggle_comment_like', {'p_comment': id}) as Map);

  Future<void> sharePost(int id, {int? convId}) async {
    await rpc('share_post', {'p_post': id, 'p_conv': convId});
  }

  Future<List<Map<String, dynamic>>> listGroups({String q = '', String? kind}) async {
    final r = await rpc('list_groups', {'p_q': q, 'p_kind': kind}) as List;
    return r.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  Future<Map<String, dynamic>> signupSuggestions() async => Map<String, dynamic>.from(await rpc('signup_suggestions') as Map);

  Future<void> joinSuggestedGroup(int id) async { await rpc('join_suggested_group', {'p_id': id}); }

  Future<dynamic> joinGroup(int cid) => rpc('join_group', {'p_cid': cid});

  Future<dynamic> leaveGroup(int cid) => rpc('leave_group', {'p_cid': cid});

  Future<List<Map<String, dynamic>>> listConversations() async {
    final r = await rpc('my_conversations') as List;
    // my_conversations بيرجّع آخر رسالة في أعمدة last_* — لازم تتحوّل لـ 'last'
    // وإلا القايمة بتفضل تقرا فاضية وتكتب «مفيش رسايل لسه» على كل صف.
    return r.map((e) => convShape(e)).toList();
  }

  Future<Map<String, dynamic>> updateProfile({String? name, String? bio, String? city, String? school}) async {
    final row = await sb.from('profiles').update({
      if (name != null) 'name': name,
      if (bio != null) 'bio': bio,
      if (city != null) 'city': city,
      if (school != null) 'school': school,
    }).eq('id', uid!).select().single();
    return Map<String, dynamic>.from(row);
  }

  /// سجل النقاط: الرصيد الحالي + كل حركة (المقدار والسبب والوقت).
  Future<Map<String, dynamic>> myPointsLog({int limit = 200}) async =>
      Map<String, dynamic>.from((await rpc('my_points_log', {'p_limit': limit})) as Map);

  Future<List<Map<String, dynamic>>> pointsHistory() async {
    final r = await sb.from('points_log').select().eq('user_id', uid!).order('created_at', ascending: false).limit(100);
    return (r as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  Future<dynamic> block(String id) => rpc('block_user', {'p_id': id});

}

extension GroupApi on Api {
  Future<Map<String, dynamic>> groupPermissions(int cid) async => Map<String, dynamic>.from(
    (await rpc('group_permissions', {'p_cid': cid})) as Map? ?? {});
  Future<void> setGroupAdminsOnly(int cid, bool enabled) async {
    await rpc('set_group_admins_only', {'p_cid': cid, 'p_enabled': enabled});
  }
  Future<void> setGroupMemberAdmin(int cid, String member, bool enabled) async {
    await rpc('set_group_member_admin', {'p_cid': cid, 'p_uid': member, 'p_admin': enabled});
  }
  Future<void> checkGroupSend(int cid) async {
    if (await rpc('group_message_allowed', {'p_cid': cid}) != true) throw ApiError('group_admins_only_notice');
  }

  Future<Map<String, dynamic>> groupInfo(int cid) async =>
      Map<String, dynamic>.from((await rpc('group_info', {'p_cid': cid})) ?? {});

  Future<String> resetGroupInvite(int cid) async => '${await rpc('reset_group_invite', {'p_cid': cid})}';

  Future<dynamic> groupByCode(String code) => rpc('group_by_code', {'p_code': code});

  Future<int> joinByCode(String code) async => (await rpc('join_group_by_code', {'p_code': code})) as int;

  Future<void> updateGroup(int cid, {String? name, String? description, String? photo}) =>
      rpc('update_group', {'p_cid': cid, 'p_name': name, 'p_description': description, 'p_photo': photo});

  Future<void> setMySettings({bool? notif, bool? quiet, bool? rank}) =>
      rpc('set_my_settings', {'p_notif': notif, 'p_quiet': quiet, 'p_rank': rank});

  Future<List> myBlocked() async => (await rpc('my_blocked') as List?) ?? [];

  Future<void> unblock(String id) => rpc('unblock_user', {'p_id': id});

  Future<void> deleteMyAccount() => rpc('delete_my_account');
}

/// App-wide state: session, settings, realtime events.
class AppState extends ChangeNotifier {
  void sendTyping(int cid) => api.sendTyping(cid);

  Api api = Api();
  Future<void> Function()? beforeLogout;
  late SharedPreferences prefs;
  Map<String, dynamic>? me;
  String lang = 'ar';
  String themeMode = 'dark';
  int appearance = 2; // 0 فاتح، 2 داكن (الافتراضي). مفيش وضع تالت.
  bool glass = true; // شكل التطبيق: زجاج (جديد) أو عادي (زي الأول)
  bool ready = false;
  List<dynamic> convs = [];
  /// استحقاقات الخطة زي ما السيرفر رجّعها. التطبيق بيعرض المقفول منها وبس.
  Map<String, dynamic>? ent;
  RealtimeChannel? _ch;
  final events = StreamController<Map<String, dynamic>>.broadcast();

  bool get loggedIn => me != null;

  bool get needsSignupSuggestions => loggedIn && prefs.getBool('signup_suggestions_${_accountKey()}') == true;

  Future<void> finishSignupSuggestions() async {
    await prefs.remove('signup_suggestions_${_accountKey()}');
    notifyListeners();
  }

  /// شاشة الترحيب بتظهر مرة واحدة لكل مستخدم (العلامة محفوظة على السيرفر وعلى الجهاز).
  bool get needsWelcome {
    if (me == null) return false;
    if (me!['welcome_seen'] == true) return false;
    final u = api.uid;
    return !(u != null && (prefs.getBool('welcome_$u') ?? false));
  }

  Future<void> setSetting(String key, bool v) async {
    me = {...?me, key: v};
    notifyListeners();
    try {
      await api.setMySettings(
        notif: key == 'notif_enabled' ? v : null,
        quiet: key == 'quiet_hours' ? v : null,
        rank: key == 'show_in_ranking' ? v : null,
      );
    } catch (_) {}
  }

  Future<void> deleteAccount() async {
    await api.deleteMyAccount();
    await logout();
  }

  Future<void> markWelcomeSeen() async {
    final u = api.uid;
    if (u != null) prefs.setBool('welcome_$u', true);
    me = {...?me, 'welcome_seen': true};
    notifyListeners();
    try { await api.rpc('mark_welcome_seen'); } catch (_) {}
  }
  int get unreadTotal => convs.fold<int>(0, (a, c) => a + ((c['unread'] ?? 0) as num).toInt());

  Future<void> init() async {
    try {
      prefs = await SharedPreferences.getInstance();
      // الويب بيفتح إنجليزي افتراضيًا؛ المستخدم يقدر يحوّل عربي من الإعدادات.
      lang = prefs.getString('lang') ?? (kIsWeb ? 'en' : 'ar');
      gLang = lang;
      themeMode = prefs.getString('theme') ?? 'dark';
      if (kConfigured) {
        await Supabase.initialize(
          url: kSupabaseUrl,
          anonKey: kSupabaseKey,
          authOptions: FlutterAuthClientOptions(
            localStorage: SecureSessionStorage(
              persistSessionKey: supabaseSessionKey(kSupabaseUrl),
            ),
          ),
        );
      }
      // الشكل محفوظ لكل حساب. لازم نقراه بعد تهيئة Supabase، لأن api.uid بيروح
      // على Supabase.instance.client وده بيرمي قبل التهيئة (وده كان بيعلّق شاشة البداية).
      appearance = prefs.getInt('appearance_${_accountKey()}') ?? 2;
      if (appearance != 0) appearance = 2;
      // الزجاج أو العادي: محفوظ لكل حساب زي الفاتح والداكن.
      glass = prefs.getBool('glass_${_accountKey()}') ?? true;
      gGlass.value = glass;
      if (kConfigured && api.sb.auth.currentSession != null) {
        try {
          me = await api.me();
          _loadLook();
          _connect();
          refreshConvs();
        } on ApiError catch (e) {
          // بنخرج بس لما السيرفر يرفض الجلسة فعلًا. انقطاع نت أو سيرفر واقع
          // مش سبب لطرد المستخدم من حسابه.
          const authFail = {'forbidden', 'banned', 'suspended', 'unauthorized'};
          if (authFail.contains(e.code)) {
            final u = api.sb.auth.currentUser;
            final prov = u?.appMetadata['provider']?.toString() ?? '';
            if (prov == 'google') {
              // حساب جوجل لسه من غير ملف: منسجلش خروج، بنكمّل من الشاشة.
              googleInvite = prefs.getString('google_invite') ?? '';
              googleName = prefs.getString('google_name') ?? '';
              googlePending = true;
            } else {
              await logout(notify: false);
            }
          }
        }
      }
      const demo = String.fromEnvironment('DEMO_LOGIN');
      if (kConfigured && demo.isNotEmpty && me == null) {
        try { await login(demo.split('|')[0], demo.split('|')[1]); } catch (_) {}
      }
    } catch (_) {
      // أي فشل عند البدء مينفعش يعلّق شاشة البداية.
    } finally {
      ready = true;
      notifyListeners();
      if (me != null) loadEntitlements();
    }
  }

  /// مفتاح الحساب للتخزين المحلي، وآمن قبل تهيئة Supabase.
  String _accountKey() {
    try {
      return api.uid ?? 'anon';
    } catch (_) {
      return 'anon';
    }
  }

  void setMe(Map<String, dynamic> m) { me = m; notifyListeners(); }
  void setLang(String l) { lang = l; gLang = l; prefs.setString('lang', l); prefs.setString('lang_${_accountKey()}', l); notifyListeners(); }
  void setTheme(String t) { themeMode = t; prefs.setString('theme', t); prefs.setString('theme_${_accountKey()}', t); notifyListeners(); }
  void setAppearance(int v) { appearance = v == 0 ? 0 : 2; prefs.setInt('appearance_${_accountKey()}', v); notifyListeners(); }
  void setGlass(bool v) { glass = v; gGlass.value = v; prefs.setBool('glass_${_accountKey()}', v); notifyListeners(); }
  String t(String k) => tr(lang, k);
  String err(Object e) {
    if (e is ApiError && (e.msg?.trim().isNotEmpty ?? false)) return e.msg!.trim();
    final code = e is ApiError ? e.code : 'error';
    final txt = t(code);
    return txt == code ? t('error_generic') : txt;
  }

  void _loadLook() {
    themeMode = prefs.getString('theme_${_accountKey()}') ?? prefs.getString('theme') ?? themeMode;
    appearance = prefs.getInt('appearance_${_accountKey()}') ?? appearance;
    if (appearance != 0) appearance = 2;
    glass = prefs.getBool('glass_${_accountKey()}') ?? true;
    gGlass.value = glass;
    lang = prefs.getString('lang_${_accountKey()}') ?? lang;
    gLang = lang;
  }

  Future<void> _enter() async {
    me = await api.me();
    _loadLook();
    _connect();
    refreshConvs();
    notifyListeners();
  }

  Future<void> login(String id, String pw) async {
    if (!kConfigured) throw ApiError('network');
    try {
      await api.sb.auth.signInWithPassword(email: _loginEmail(id), password: pw);
    } catch (e) { throw _wrap(e); }
    try { await _enter(); } on ApiError catch (e) {
      // banned or suspended profile: reads fail
      await api.sb.auth.signOut();
      throw ApiError(e.code == 'network' ? 'network' : 'banned');
    }
  }

  /// b: invite, name, password, and email or phone
  /// كود الدعوة والاسم اللي اتكتبوا قبل ما الشخص يدوس على جوجل، بنكمّل بيهم بعد الرجوع.
  String googleInvite = '';
  String googleName = '';

  /// حساب جوجل اتأكد بس ملفه لسه مش موجود (كود أو اسم ناقص، أو كود غلط).
  bool googlePending = false;
  String? googleError;

  /// google_sign_in.initialize بتشتغل مرة واحدة في عمر التطبيق.
  bool _googleReady = false;
  String? _googleNonce;

  /// nonce عشوائي (٣٢ بايت) للدخول بجوجل.
  static String _newNonce() {
    const chars =
        'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._';
    final r = Random.secure();
    return List.generate(32, (_) => chars[r.nextInt(chars.length)]).join();
  }

  /// التسجيل بحساب جوجل — النافذة الأصلية جوه التطبيق (Credential Manager).
  /// مفيش متصفح ولا تاب ولا أي خط رجعة: لو النافذة مشتغلتش بنقولها للمستخدم.
  Future<void> googleSignIn({String invite = '', String name = ''}) async {
    if (!kConfigured) throw ApiError('network');
    googleInvite = invite.trim();
    googleName = name.trim();
    try {
      await prefs.setString('google_invite', googleInvite);
      await prefs.setString('google_name', googleName);
    } catch (_) {}

    final g = GoogleSignIn.instance;
    if (!_googleReady) {
      _googleNonce = _newNonce();
      final hashed = sha256.convert(utf8.encode(_googleNonce!)).toString();
      try {
        await g.initialize(
          serverClientId: kGoogleServerClientId,
          nonce: hashed,
        );
        _googleReady = true;
      } on StateError {
        _googleReady = true;
      } catch (_) {
        throw ApiError('google_unavailable');
      }
    }

    final GoogleSignInAccount acc;
    try {
      acc = await g.authenticate().timeout(const Duration(seconds: 90));
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw ApiError('google_canceled');
      }
      throw ApiError('google_unavailable');
    } catch (_) {
      throw ApiError('google_unavailable');
    }

    final idToken = acc.authentication.idToken;
    if (idToken == null || idToken.isEmpty) {
      throw ApiError('google_unavailable');
    }
    try {
      await api.sb.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
        nonce: _googleNonce,
      );
    } catch (e) {
      throw _wrap(e);
    }
    final err = await finishGoogle(null);
    if (err != null && !googlePending) throw ApiError(err);
  }

  /// الرجوع من جوجل: بناخد اللينك بنفسنا، وبنكمّل الملف بكود الدعوة والاسم.
  /// بترجع كود الخطأ، أو null لو دخل خلاص.
  Future<String?> finishGoogle([Uri? link]) async {
    if (!kConfigured) return 'network';
    if (link != null) {
      // الكود بيتصرف هنا. لو السيرفر صرفه قبل كده، الخطأ بيتجاهل والجلسة بتتقرأ زي ما هي.
      try { await api.sb.auth.getSessionFromUrl(link); } catch (_) {}
    }
    var waited = 0;
    while (api.sb.auth.currentSession == null && waited < 40) {
      await Future.delayed(const Duration(milliseconds: 250));
      waited++;
    }
    if (api.sb.auth.currentSession == null) return 'google_failed';
    final uid = api.sb.auth.currentUser?.id;
    if (uid == null) return 'google_failed';
    bool exists;
    try {
      exists = await api.sb.from('profiles').select('id').eq('id', uid).maybeSingle() != null;
    } catch (_) { return 'network'; }
    if (exists) {
      await _afterGoogle();
      return null;
    }
    // مابنستخدمش اسم حساب جوجل خالص: الاسم اللي بيكتبه هو اللي بيظهر للناس.
    final code = (googleInvite.isNotEmpty ? googleInvite : (prefs.getString('google_invite') ?? '')).trim();
    final nm = (googleName.isNotEmpty ? googleName : (prefs.getString('google_name') ?? '')).trim();
    if (code.isEmpty || nm.isEmpty) {
      googleInvite = code;
      googleName = nm;
      googlePending = true;
      googleError = null;
      notifyListeners();
      return code.isEmpty ? 'invite_required' : 'name_required';
    }
    final err = await _completeGoogle(code, nm);
    if (err != null) {
      googlePending = true;
      googleError = err;
      notifyListeners();
      return err;
    }
    await _afterGoogle();
    return null;
  }

  /// من الشاشة: كمّل حساب جوجل بالكود والاسم اللي كتبهم.
  Future<String?> completeGoogleSignup(String code, String name) async {
    if (!kConfigured) return 'network';
    final c = code.trim();
    final n = name.trim();
    if (c.isEmpty) return 'invite_required';
    if (n.isEmpty) return 'name_required';
    final err = await _completeGoogle(c, n);
    if (err != null) {
      googleError = err;
      notifyListeners();
      return err;
    }
    await _afterGoogle();
    return null;
  }

  Future<String?> _completeGoogle(String code, String name) async {
    try {
      await api.rpc('complete_google_signup', {'p_invite': code, 'p_name': name});
      return null;
    } catch (e) {
      return e is ApiError ? e.code : 'error';
    }
  }

  Future<void> _afterGoogle() async {
    googlePending = false;
    googleError = null;
    googleInvite = '';
    googleName = '';
    try {
      await prefs.remove('google_invite');
      await prefs.remove('google_name');
      // ذاكرة المساعد على الجهاز بتتمسح كمان: مفيش حقائق شخصية تفضل بعد الخروج.
      final uid = api.uid;
      if (uid != null) await prefs.remove('ai_mem_$uid');
    } catch (_) {}
    await _enter();
  }

  Future<void> register(Map<String, dynamic> b) async {
    if (!kConfigured) throw ApiError('network');
    final invite = (b['invite'] ?? '').toString().trim();
    if (invite.isEmpty) throw ApiError('invite_required');
    // الكود بيتأكد على السيرفر تاني وقت إنشاء الحساب، فالاستعلام ده للسرعة بس.
    // لو الخادم رفضه (صلاحية أو نت) مابنمنعش التسجيل، والدالة هي اللي بتحكم.
    bool ok;
    try {
      ok = await api.rpc('check_invite', {'p_code': invite}) == true;
    } catch (_) {
      ok = true;
    }
    if (!ok) throw ApiError('invalid_invite');
    final contact = (b['email'] ?? b['phone'] ?? '').toString().trim();
    if (contact.isEmpty) throw ApiError('phone_or_email');
    if (b['email'] == null && !RegExp(r'^01[0125][0-9]{8}$').hasMatch(contact)) throw ApiError('bad_phone');
    // التسجيل بقى عبر دالة السيرفر: بتعمل المستخدم غير مؤكد، وتبعت إيميل
    // تأكيد بلينك بيفتح التطبيق. مفيش جلسة قبل التأكيد.
    try {
      final res = await api.sb.functions.invoke('signup', body: {
        'email': _loginEmail(contact),
        'password': b['password'],
        'name': b['name'],
        'invite': invite,
      }).timeout(const Duration(seconds: 25));
      final d = res.data;
      final ok = d is Map && d['ok'] == true;
      if (!ok) {
        final code = d is Map ? '${d['error'] ?? 'error'}' : 'error';
        if (code == 'already_confirmed') {
          await api.sb.auth.signInWithPassword(email: _loginEmail(contact), password: b['password']);
        } else {
          throw ApiError(code);
        }
      } else {
        // مستخدم جديد: بنرجع علامة إن التأكيد مطلوب بدل ما نكمل دخول.
        pendingConfirmEmail = _loginEmail(contact);
        // لو السيرفر قال إن الإيميل مطلعش، الحساب اتعمل برضه — بنعرض «ابعت تاني».
        pendingMailFailed = d is Map && d['sent'] == false;
        return;
      }
    } on TimeoutException {
      throw ApiError('server_down');
    } catch (e) {
      final code = e is ApiError ? e.code : _wrap(e).code;
      if (code == 'already_confirmed') {
        // الإيميل متسجل ومتأكد: لو الباسورد اللي كتبه صح بندخّله على طول،
        // ولو غلط بنقوله إن عنده حساب يسجّل بيه بدل ما يعمل واحد جديد.
        try {
          await api.sb.auth.signInWithPassword(email: _loginEmail(contact), password: '${b['password']}');
          pendingConfirmEmail = null;
          pendingMailFailed = false;
        } catch (_) {
          throw ApiError('already_confirmed');
        }
      } else {
        throw await _wrapAsync(e);
      }
    }
    final uid = api.uid;
    if (uid != null) await prefs.setBool('signup_suggestions_$uid', true);
    await _enter();
  }

  /// الإيميل اللي مستني تأكيد (شاشة «بعتنالك لينك»).
  String? pendingConfirmEmail;

  /// الحساب اتعمل بس إيميل التأكيد مطلعش — الشاشة بتقول له يبعت تاني.
  bool pendingMailFailed = false;

  Future<void> logout({bool notify = true}) async {
    // الخروج لازم يقفل الغرفة الصوتية الأول، وإلا المايك يفضل شغال.
    try { await RoomSession.leave(); } catch (_) {}
    await _ch?.unsubscribe();
    _ch = null;
    try { await beforeLogout?.call(); } catch (_) {}
    try { await api.sb.auth.signOut(); } catch (_) {}
    // الكاش كله بيتمسح: روابط موقعة، بيانات أعضاء، استحقاقات،
    // وبيانات جوجل المؤقتة (وعلى الجهاز كمان) — مفيش حاجة تفضل لحساب قديم.
    api.clearCache();
    ent = null;
    googleInvite = '';
    googleName = '';
    pendingConfirmEmail = null;
    pendingMailFailed = false;
    try {
      await prefs.remove('google_invite');
      await prefs.remove('google_name');
    } catch (_) {}
    me = null;
    convs = [];
    if (notify) notifyListeners();
  }

  /// إعادة إرسال إيميل التأكيد.
  Future<bool> resendConfirm(String email) async {
    try {
      final res = await api.sb.functions.invoke('signup', body: {'email': email, 'resend': true});
      return res.data is Map && (res.data as Map)['ok'] == true;
    } catch (_) {
      return false;
    }
  }

  /// تأكيد الإيميل بالتوكن اللي جاي من اللينك.
  Future<bool> confirmEmail(String tokenHash) async {
    try {
      final r = await api.sb.auth.verifyOTP(type: OtpType.signup, tokenHash: tokenHash);
      if (r.session != null) {
        pendingConfirmEmail = null;
        await _enter();
        return true;
      }
    } catch (_) {}
    return false;
  }

  /// تأكيد الإيميل بالجلسة اللي راجعة في الـfragment (لينك https من سوبابيز).
  Future<bool> confirmSession(Uri uri) async {
    try {
      final r = await api.sb.auth.getSessionFromUrl(uri);
      if (r.session.accessToken.isNotEmpty) {
        pendingConfirmEmail = null;
        await _enter();
        return true;
      }
    } catch (_) {}
    return false;
  }

  Future<void> refreshMe() async { me = await api.me(); notifyListeners(); }

  Future<void> loadEntitlements() async {
    try { ent = await api.myEntitlements(); notifyListeners(); } catch (_) {}
  }

  Future<void> refreshConvs() async {
    try {
      convs = await api.listConversations();
      notifyListeners();
    } catch (_) {}
  }

  /// نفس refreshConvs بس بتجمّع النداءات: لو ١٠ رسايل وصلوا في ثانيتين،
  /// بنعمل طلب واحد للقايمة بدل ١٠. ده اللي كان بيخنق الشاشة مع الريلتايم.
  Timer? _convsDebounce;
  void refreshConvsSoon() {
    if (_convsDebounce?.isActive ?? false) return;
    _convsDebounce = Timer(const Duration(milliseconds: 1200), refreshConvs);
  }

  void _connect() {
    _ch?.unsubscribe();
    final sb = api.sb;
    final uid = api.uid;
    if (uid == null) return;
    _ch = sb.channel('app-$uid')
      .onPostgresChanges(event: PostgresChangeEvent.insert, schema: 'public', table: 'messages', callback: (p) async {
        try {
          final m = (await api.enrich([p.newRecord])).first;
          events.add({'type': 'message', 'message': m});
          refreshConvsSoon();
        } catch (_) {}
      })
      .onPostgresChanges(event: PostgresChangeEvent.update, schema: 'public', table: 'messages', callback: (p) {
        if (p.newRecord['deleted'] == true) { events.add({'type': 'message_deleted', 'conv_id': p.newRecord['conv_id'], 'id': p.newRecord['id']}); refreshConvsSoon(); }
      })
      .onPostgresChanges(event: PostgresChangeEvent.update, schema: 'public', table: 'members', callback: (p) {
        if (p.newRecord['last_read_id'] != null) events.add({'type': 'read', 'conv_id': p.newRecord['conv_id']});
        if (p.newRecord['user_id'] == uid) events.add({'type': 'group_permissions', 'conv_id': p.newRecord['conv_id']});
      })
      .onPostgresChanges(event: PostgresChangeEvent.update, schema: 'public', table: 'conversations', callback: (p) {
        if (p.newRecord['type'] == 'group') events.add({'type': 'group_permissions', 'conv_id': p.newRecord['id']});
      })
      .onPostgresChanges(event: PostgresChangeEvent.insert, schema: 'public', table: 'message_reactions', callback: (p) {
        final r = p.newRecord;
        events.add({'type': 'reaction', 'message_id': r['message_id'], 'user_id': r['user_id'], 'emoji': r['emoji'], 'deleted': false});
      })
      .onPostgresChanges(event: PostgresChangeEvent.delete, schema: 'public', table: 'message_reactions', callback: (p) {
        final r = p.oldRecord;
        events.add({'type': 'reaction', 'message_id': r['message_id'], 'user_id': r['user_id'], 'deleted': true});
      })
      .onPostgresChanges(event: PostgresChangeEvent.insert, schema: 'public', table: 'posts', callback: (_) => events.add({'type': 'post'}))
      .onPostgresChanges(event: PostgresChangeEvent.update, schema: 'public', table: 'posts', callback: (_) => events.add({'type': 'post'}))
      .onPostgresChanges(event: PostgresChangeEvent.update, schema: 'public', table: 'profiles', filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'id', value: uid), callback: (p) {
        if (me != null) { me!['points'] = p.newRecord['points']; notifyListeners(); }
      })
      .subscribe();
  }

  bool get isSuperAdmin => (me?['role'] ?? '') == 'super_admin';
}
/// صف محادثة جاي من my_conversations: بيضيف آخر رسالة كـ map جاهز للعرض
/// (نص/صورة/ستيكر/ملف + وقتها)، وبيتستخدم في القايمة وفي شاشة الشات.
Map<String, dynamic> convShape(dynamic c) {
  final m = Map<String, dynamic>.from(c as Map);
  m['last'] = m['last_id'] == null ? null : {
    'id': m['last_id'],
    'text': m['last_text'] ?? '',
    'image': m['last_image'],
    'sticker': m['last_sticker'],
    'file': m['last_file'],
    'voice_ms': m['last_voice_ms'],
    'sender_name': m['last_sender'],
    'created_at': m['last_at'],
  };
  return m;
}

/// ملخص رياكشنز الرسالة: إيموجي -> عدد.
Map<String, int> rxCounts(dynamic raw) {
  final out = <String, int>{};
  if (raw is List) {
    for (final r in raw) {
      final e = '${(r as Map)['emoji'] ?? ''}';
      if (e.isEmpty) continue;
      out[e] = (out[e] ?? 0) + 1;
    }
  }
  return out;
}

/// إيموجي المستخدم الحالي على الرسالة، أو null.
String? rxMine(dynamic raw, String? uid) {
  if (raw is List) {
    for (final r in raw) {
      if ('${(r as Map)['user_id']}' == uid) return '${(r as Map)['emoji']}';
    }
  }
  return null;
}

/// العربون على مبلغ معين. بيحسب بنفس طريقة الداتابيز (تقريب لفوق).
int? depositFor(Map<String, dynamic>? pay, int total) {
  if (pay == null) return null;
  final kind = '${pay['deposit_kind'] ?? 'none'}';
  final fix = (pay['deposit_fixed'] as num?)?.toInt() ?? 0;
  final pct = (pay['deposit_percent'] as num?)?.toInt() ?? 0;
  if (kind == 'fixed' && fix > 0) return fix;
  if (kind == 'percent' && pct > 0) return (total * pct / 100).ceil();
  return null;
}
