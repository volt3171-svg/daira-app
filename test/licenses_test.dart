import 'package:app/licenses.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

/// رخصة نص القرآن (مشروع تنزيل) بتطلب إن إشعار حقوق النشر يفضل مع النص،
/// وإن المصدر يتذكر مع لينك لـ tanzil.net. الاختبار ده بيمنع أي بيلد من
/// غير ما الإشعار يبقى مسجل في صفحة التراخيص.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('إشعار حقوق نص القرآن مسجل في التراخيص بالنص الكامل', () async {
    registerAppLicenses();
    final entries = await LicenseRegistry.licenses.toList();
    final tanzil = entries.where((e) => e.packages.contains('Tanzil Quran Text (Uthmani)')).toList();
    expect(tanzil, isNotEmpty, reason: 'ترخيص مشروع تنزيل مش مسجل');

    final text = tanzil.first.paragraphs.map((p) => p.text).join('\n');
    expect(text.contains('Tanzil Project'), isTrue, reason: 'اسم المشروع');
    expect(text.contains('tanzil.net'), isTrue, reason: 'لينك المصدر');
    expect(text.contains('CHANGING IT IS NOT ALLOWED'), isTrue, reason: 'شرط عدم التغيير');
    expect(text.contains('Copyright (C) 2007-2026 Tanzil Project'), isTrue, reason: 'حقوق النشر');
  });

  test('ترخيص UI Moments لسه مسجل', () async {
    final entries = await LicenseRegistry.licenses.toList();
    final ui = entries.where((e) => e.packages.contains('UI Moments')).toList();
    expect(ui, isNotEmpty);
    expect(ui.first.paragraphs.map((p) => p.text).join('\n').contains('MIT License'), isTrue);
  });
}
