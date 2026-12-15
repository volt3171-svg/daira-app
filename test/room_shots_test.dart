import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:app/api.dart';
import 'package:app/screens/study_rooms.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import '_harness.dart';

final Map<String, dynamic> sampleRoom = {
  'name': 'غرفة مذاكرة',
  'count': 2,
  'studying': 1,
  'focus_started_at': null,
  'focus_secs': 0,
  'secs': 0,
  'goal_minutes': 600,
  'invite_code': 'DAIRA123',
  'owner': true,
  'members': [
    {'name': 'medo', 'me': true, 'secs': 0, 'focusing': false},
    {'name': 'أحمد عبد الرحمن السيد الطويل جدا', 'me': false, 'secs': 1500, 'focusing': true},
  ],
  'notes': [
    {'name': 'medo', 'me': true, 'body': 'سلام عليكم'},
    {'name': 'أحمد', 'me': false, 'body': 'مذاكرة من ٣ لـ ٥'},
    {'name': 'أحمد عبد الرحمن السيد الطويل جدا جدا', 'me': true, 'body': 'دي ملاحظة طويلة شوية عشان نتأكد إن الاسم والملاحظة مش بيتلخبطوا مع بعض خالص في الكارت.'},
  ],
};

void main() {
  testWidgets('شاشة الغرفة', (t) async {
    await loadPreviewFonts();
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);

    await t.pumpWidget(RepaintBoundary(
      key: const ValueKey('shot'),
      child: ChangeNotifierProvider<AppState>.value(
        value: AppState(),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: harnessTheme(),
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate, GlobalCupertinoLocalizations.delegate],
          home: StudyRoomScreen(roomId: 1, initial: sampleRoom),
        ),
      ),
    ));
    await t.pump();
    await t.pump(const Duration(seconds: 6));
    await t.drag(find.byType(ListView).first, const Offset(0, -620));
    await t.pump(const Duration(seconds: 1));

    final b = t.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
    final img = await b.toImage(pixelRatio: 3.0);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    File('/downloads/room_notes.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    img.dispose();
  });
}
