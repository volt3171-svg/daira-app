import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/widgets.dart';

Future<void> loadPreviewFonts() async {
  for (final entry in {
    'Noto Sans Arabic': ['assets/fonts/NotoSansArabic-Regular.ttf', 'assets/fonts/NotoSansArabic-Bold.ttf'],
    'Noto Sans': ['assets/fonts/NotoSans-Regular.ttf', 'assets/fonts/NotoSans-Bold.ttf'],
    'Plus Jakarta Sans': ['assets/fonts/PlusJakartaSans-Regular.ttf', 'assets/fonts/PlusJakartaSans-Medium.ttf', 'assets/fonts/PlusJakartaSans-Bold.ttf', 'assets/fonts/PlusJakartaSans-ExtraBold.ttf'],
    'Tajawal': ['assets/fonts/Tajawal-Regular.ttf', 'assets/fonts/Tajawal-Medium.ttf', 'assets/fonts/Tajawal-Bold.ttf', 'assets/fonts/Tajawal-ExtraBold.ttf'],
    'Changa': ['assets/fonts/Changa-Regular.ttf', 'assets/fonts/Changa-Medium.ttf', 'assets/fonts/Changa-SemiBold.ttf', 'assets/fonts/Changa-Bold.ttf', 'assets/fonts/Changa-ExtraBold.ttf'],
  }.entries) {
    final loader = FontLoader(entry.key);
    for (final f in entry.value) {
      loader.addFont(Future.value(ByteData.sublistView(File(f).readAsBytesSync())));
    }
    await loader.load();
  }
  final icons = FontLoader('MaterialIcons');
  icons.addFont(Future.value(ByteData.sublistView(File(
      '/home/sandbox/sdk/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf').readAsBytesSync())));
  await icons.load();
}

/// نفس ثيم التطبيق، بس بخط عربي واحد لكل الأوزان لأن هارنس الاختبار مابيسجّلش أوزان.
ThemeData harnessTheme({Brightness brightness = Brightness.dark}) {
  final t = buildTheme(brightness, step: brightness == Brightness.dark ? 2 : 0);
  const ar = TextStyle(fontFamily: kAppFont, fontFamilyFallback: ['Tajawal', 'Noto Sans Arabic', 'Noto Sans'], fontWeight: FontWeight.w700);
  TextStyle? norm(TextStyle? st) => st?.copyWith(
      fontFamily: kAppFont,
      fontFamilyFallback: const ['Tajawal', 'Noto Sans Arabic', 'Noto Sans'],
      fontWeight: (st.fontWeight ?? FontWeight.w400).index >= FontWeight.w600.index ? FontWeight.w700 : FontWeight.w400);
  TextStyle? head(TextStyle? st) => st?.copyWith(
      fontFamily: kHeadFont,
      fontFamilyFallback: const ['Tajawal', 'Noto Sans Arabic'],
      fontWeight: (st.fontWeight ?? FontWeight.w400).index >= FontWeight.w600.index ? FontWeight.w700 : FontWeight.w500);
  final base = t.textTheme.apply(fontFamily: kAppFont, fontFamilyFallback: const ['Noto Sans Arabic', 'Noto Sans']);
  return t.copyWith(
    textTheme: base.copyWith(
      displayLarge: head(base.displayLarge), displayMedium: head(base.displayMedium), displaySmall: head(base.displaySmall),
      headlineLarge: head(base.headlineLarge), headlineMedium: head(base.headlineMedium), headlineSmall: head(base.headlineSmall),
      titleLarge: head(base.titleLarge), titleMedium: head(base.titleMedium), titleSmall: norm(base.titleSmall),
      bodyLarge: norm(base.bodyLarge), bodyMedium: norm(base.bodyMedium), bodySmall: norm(base.bodySmall),
      labelLarge: norm(base.labelLarge), labelMedium: norm(base.labelMedium), labelSmall: norm(base.labelSmall),
    ),
    appBarTheme: t.appBarTheme.copyWith(
        titleTextStyle: (t.appBarTheme.titleTextStyle ?? const TextStyle())
            .copyWith(fontFamily: kHeadFont, fontFamilyFallback: const ['Tajawal'], fontWeight: FontWeight.w700)),
    // من غير ما نلغي ألوان أزرار التطبيق: بنغير الخط بس
    filledButtonTheme: FilledButtonThemeData(
        style: (t.filledButtonTheme.style ?? const ButtonStyle()).copyWith(
            textStyle: WidgetStatePropertyAll(ar.copyWith(fontSize: 13)))),
  );
}


/// كيبورد مرسوم للرندرات بس: بيحاكي كيبورد التليفون عشان الشاشات اللي فيها
/// إدخال تبان زي الجهاز الحقيقي (مربع الكتابة فوق الكيبورد مش في فراغ).
Widget fakeKeyboard({double height = 300}) {
  const keys = ['ض', 'ص', 'ث', 'ق', 'ف', 'غ', 'ع', 'ه', 'خ', 'ح'];
  const keys2 = ['ش', 'س', 'ي', 'ب', 'ل', 'ا', 'ت', 'ن', 'م', 'ك'];
  const keys3 = ['ئ', 'ء', 'ؤ', 'ر', 'لا', 'ى', 'ة', 'و', 'ز', 'ظ'];
  Widget row(List<String> ks) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
        child: Row(
          children: [
            for (final k in ks)
              Expanded(
                child: Container(
                  height: 40,
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color(0xFF3A3F4B),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(k,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontFamily: 'Tajawal')),
                ),
              ),
          ],
        ),
      );
  return Container(
    height: height,
    decoration: const BoxDecoration(
      color: Color(0xFF2B303B),
      border: Border(top: BorderSide(color: Color(0xFF4A5160), width: 1)),
    ),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        row(keys),
        row(keys2),
        row(keys3),
        Padding(
          padding: const EdgeInsets.fromLTRB(6, 4, 6, 10),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                    color: const Color(0xFF3A3F4B),
                    borderRadius: BorderRadius.circular(6)),
                child: const Text('١٢٣',
                    style: TextStyle(
                        color: Colors.white, fontSize: 12, fontFamily: 'Tajawal')),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Container(
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                      color: const Color(0xFF3A3F4B),
                      borderRadius: BorderRadius.circular(6)),
                  child: const Text('مسافة',
                      style: TextStyle(
                          color: Colors.white70, fontSize: 12, fontFamily: 'Tajawal')),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                width: 70,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                    color: const Color(0xFF4C5566),
                    borderRadius: BorderRadius.circular(6)),
                child: const Text('إرسال',
                    style: TextStyle(
                        color: Colors.white, fontSize: 12, fontFamily: 'Tajawal')),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}


/// خط إيموجي حقيقي للرندرات (المحاكي مش بيجي بخط إيموجي، فبيطلع مربعات).
Future<void> loadEmojiFont() async {
  const paths = [
    '/tmp/flutter/engine/src/flutter/txt/third_party/fonts/NotoColorEmoji.ttf',
    '/usr/lib/firefox-esr/fonts/TwemojiMozilla.ttf',
  ];
  for (final p in paths) {
    final f = File(p);
    if (!f.existsSync()) continue;
    final loader = FontLoader('NotoColorEmoji')
      ..addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    await loader.load();
    return;
  }
}
