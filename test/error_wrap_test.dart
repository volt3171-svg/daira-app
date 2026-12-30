import 'package:app/api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// الأخطاء اللي بترجع من دوال السيرفر لازم توصل بسببها الحقيقي،
/// مش رسالة «مفيش اتصال بالسيرفر».
void main() {
  test('أخطاء دوال السيرفر بتترجم لكودها الصح', () {
    String code(Object e) => wrapError(e).code;

    expect(code(FunctionsHttpException(status: 400, details: {'ok': false, 'error': 'weak_password'})), 'weak_password');
    expect(code(FunctionsHttpException(status: 400, details: {'ok': false, 'error': 'invalid_invite'})), 'invalid_invite');
    expect(code(FunctionsHttpException(status: 409, details: {'ok': false, 'error': 'already_confirmed'})), 'already_confirmed');
    expect(code(FunctionsHttpException(status: 502, details: {'ok': false, 'error': 'mail_failed'})), 'mail_failed');
    expect(code(FunctionsHttpException(status: 400, details: '{"ok":false,"error":"invalid_invite"}')), 'invalid_invite');
    expect(code(FunctionsHttpException(status: 500, details: '')), 'server_down');
    expect(code(FunctionsHttpException(status: 0, details: 'SocketException')), 'network');
    expect(code(FunctionsHttpException(status: 429, details: '')), 'too_many_requests');
  });
}
