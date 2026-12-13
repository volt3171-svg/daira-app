import 'strings.dart';

/// أسماء المناطق والمحافظات اللي بتتكتب في التطبيق بالعربي، ومعاها الاسم الإنجليزي.
///
/// القيم دي مش قايمة مقفولة في التطبيق: المستخدم بيكتب منطقته ومحافظته بنفسه،
/// والأماكن بتتكتب من لوحة الإدارة. عشان كده بنترجم المعروف هنا، وأي قيمة مش
/// موجودة بتفضل زي ما هي (بالعربي) بدل ما نطبع حاجة غلط.
const Map<String, String> kPlaceNamesEn = {
  // محافظات ومدن
  'القاهرة': 'Cairo',
  'الجيزة': 'Giza',
  'الإسكندرية': 'Alexandria',
  'اسكندرية': 'Alexandria',
  'القليوبية': 'Qalyubia',
  'الدقهلية': 'Dakahlia',
  'الشرقية': 'Sharqia',
  'المنوفية': 'Menoufia',
  'الغربية': 'Gharbia',
  'كفر الشيخ': 'Kafr El Sheikh',
  'البحيرة': 'Beheira',
  'دمياط': 'Damietta',
  'بورسعيد': 'Port Said',
  'الإسماعيلية': 'Ismailia',
  'السويس': 'Suez',
  'الفيوم': 'Fayoum',
  'بني سويف': 'Beni Suef',
  'المنيا': 'Minya',
  'أسيوط': 'Asyut',
  'سوهاج': 'Sohag',
  'قنا': 'Qena',
  'الأقصر': 'Luxor',
  'أسوان': 'Aswan',
  'البحر الأحمر': 'Red Sea',
  'مطروح': 'Matrouh',
  'شمال سيناء': 'North Sinai',
  'جنوب سيناء': 'South Sinai',
  'الوادي الجديد': 'New Valley',
  // مدن ومناطق
  'المحلة الكبرى': 'El Mahalla El Kubra',
  'المحلة': 'El Mahalla',
  'طنطا': 'Tanta',
  'المنصورة': 'Mansoura',
  'الزقازيق': 'Zagazig',
  'شبين الكوم': 'Shebin El Kom',
  'بنها': 'Banha',
  'كفر الزيات': 'Kafr El Zayat',
  'سمنود': 'Samannoud',
  'بسيون': 'Basyoun',
  'زفتى': 'Zefta',
  'مدينة نصر': 'Nasr City',
  'مصر الجديدة': 'Heliopolis',
  'المعادي': 'Maadi',
  'حلوان': 'Helwan',
  'شبرا': 'Shubra',
  'الدقي': 'Dokki',
  'المهندسين': 'Mohandessin',
  'الزمالك': 'Zamalek',
  'وسط البلد': 'Downtown',
  'التجمع الخامس': 'Fifth Settlement',
  'الشيخ زايد': 'Sheikh Zayed',
  '6 أكتوبر': '6th of October',
  'العبور': 'El Obour',
  'العاشر من رمضان': '10th of Ramadan',
  'سموحة': 'Smouha',
  'سيدي جابر': 'Sidi Gaber',
  'المنتزه': 'Montazah',
  'العجمي': 'Agami',
};

/// اسم المنطقة أو المدينة في اللغة اللي التطبيق شغال بيها.
/// في الإنجليزي: الاسم الإنجليزي لو معروف، وإلا النص زي ما هو.
String areaName(String value) {
  final v = value.trim();
  if (v.isEmpty || gLang == 'ar') return v;
  return kPlaceNamesEn[v] ?? v;
}

/// عنوان المكان المعروض: الإنجليزي لو موجود والتطبيق إنجليزي، وإلا العربي.
String placeAddress(Map<String, dynamic> place) {
  final ar = '${place['address'] ?? ''}'.trim();
  if (gLang == 'ar') return ar;
  final en = '${place['address_en'] ?? ''}'.trim();
  return en.isEmpty ? ar : en;
}

/// العنوان اللي بيتفتح في خرائط جوجل: العربي دايمًا، عشان البحث المحلي بيلاقيه.
String mapsAddress(Map<String, dynamic> place) => '${place['address'] ?? ''}'.trim();
