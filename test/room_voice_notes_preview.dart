import 'dart:io';
import 'dart:ui' as ui;
import 'package:app/screens/voice_note_controls.dart';
import 'package:app/screens/voice_sheets.dart';
import 'package:app/strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import '_harness.dart';

void main() {
  const levels = [
    .2,
    .3,
    .5,
    .7,
    .8,
    .3,
    .4,
    .6,
    .4,
    .7,
    .5,
    .9,
    .5,
    .3,
    .7,
    .6,
    .8,
    .6,
    .3,
    .2,
  ];
  for (final lang in ['ar', 'en']) {
    testWidgets('room voice note $lang', (t) async {
      await loadPreviewFonts();
      gLang = lang;
      final key = GlobalKey();
      t.view.physicalSize = const Size(360, 620);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        RepaintBoundary(
          key: key,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: harnessTheme(),
            locale: Locale(lang),
            supportedLocales: const [Locale('ar'), Locale('en')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            home: Scaffold(
              body: Align(
                alignment: Alignment.bottomCenter,
                child: VoiceChatSheet(
                  notes: [
                    {
                      'id': 1,
                      'name': lang == 'ar' ? 'نور' : 'Nour',
                      'time': '10:31',
                      'body': lang == 'ar'
                          ? 'الملخص جاهز'
                          : 'The notes are ready',
                    },
                    {
                      'id': 2,
                      'name': lang == 'ar' ? 'سارة' : 'Sara',
                      'time': '10:32',
                      'voice_path': 'sample',
                      'voice_ms': 16000,
                    },
                  ],
                  onSend: (_) {},
                  previewAudio: (_) => VoiceNotePlayer(
                    duration: const Duration(seconds: 16),
                    position: const Duration(seconds: 5),
                    levels: levels,
                    playing: false,
                    onToggle: () {},
                  ),
                  previewRecorder: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: VoiceRecordingStrip(
                      elapsed: const Duration(seconds: 8),
                      levels: levels,
                      onCancel: () {},
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(find.byType(VoiceNotePlayer), findsOneWidget);
      await t.runAsync(() async {
        final image =
            await (key.currentContext!.findRenderObject()
                    as RenderRepaintBoundary)
                .toImage(pixelRatio: 2);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        File(
          '/downloads/room-voice-notes-$lang.png',
        ).writeAsBytesSync(data!.buffer.asUint8List());
        image.dispose();
      });
    });
  }
}
