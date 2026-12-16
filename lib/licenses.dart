import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'third_party_notices.dart';

/// كل تراخيص الطرف التالت بتتسجل هنا، وصفحة «التراخيص» في الإعدادات بتقراها.
///
/// نص القرآن من مشروع تنزيل: الرخصة (CC-BY 3.0) بتطلب إن إشعار حقوق النشر
/// يفضل مع النص، وإن المصدر يتذكر مع لينك لـ tanzil.net. عشان كده نفس
/// إشعار الملف المرفق (assets/tanzil-license.txt) بيظهر هنا حرف بحرف.
void registerAppLicenses() {
  LicenseRegistry.addLicense(() async* {
    yield const LicenseEntryWithLineBreaks(['UI Moments'], kUiMomentsLicense);
  });
  LicenseRegistry.addLicense(() async* {
    final tanzil = await rootBundle.loadString('assets/tanzil-license.txt');
    yield LicenseEntryWithLineBreaks(['Tanzil Quran Text (Uthmani)'], tanzil);
  });
}
