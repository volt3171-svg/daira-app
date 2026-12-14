import 'dart:io';
import 'dart:ui' as ui;
import 'package:app/screens/voice_note_controls.dart';
import 'package:app/strings.dart';
import 'package:app/widgets.dart';
import 'package:app/glass_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import '_harness.dart';

const _wave = [
  .12,
  .22,
  .34,
  .52,
  .30,
  .82,
  .63,
  .31,
  .91,
  .63,
  .31,
  .52,
  .82,
  .46,
  .67,
  .27,
  .48,
  .75,
  .87,
  .55,
  .35,
  .57,
  .77,
  .37,
  .49,
  .26,
  .08,
];

void main() {
  for (final lang in ['ar', 'en']) {
    for (final recording in [true, false]) {
      testWidgets('voice notes $lang recording=$recording', (t) async {
        await loadPreviewFonts();
        gLang = lang;
        final ar = lang == 'ar';
        final key = GlobalKey();
        t.view.physicalSize = const Size(360, 600);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        var cancelled = false;
        var toggled = false;
        await t.pumpWidget(
          RepaintBoundary(
            key: key,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: harnessTheme(),
              locale: Locale(lang),
              supportedLocales: const [Locale('ar'), Locale('en')],
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              home: GlassBackground(
                child: Scaffold(
                  appBar: AppBar(
                    title: Text(ar ? 'شات المذاكرة' : 'Study chat'),
                  ),
                  body: Column(
                    children: [
                      const Spacer(),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Card(
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Text(
                                ar
                                    ? 'خلصت الجزء الأول؟'
                                    : 'Did you finish the first part?',
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (!recording)
                        Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Card(
                              child: Padding(
                                padding: const EdgeInsets.all(10),
                                child: SizedBox(
                                  width: 216,
                                  child: VoiceNotePlayer(
                                    duration: const Duration(seconds: 23),
                                    position: const Duration(seconds: 8),
                                    levels: _wave,
                                    playing: true,
                                    onToggle: () => toggled = true,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      if (!recording)
                        Padding(
                          padding: const EdgeInsetsDirectional.only(end: 16),
                          child: Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: Card(
                              child: TextButton.icon(
                                onPressed: () {},
                                icon: const Icon(Icons.refresh, size: 16),
                                label: Text(
                                  '${T('voice_note_not_sent')} · ${T('voice_note_retry')}',
                                ),
                              ),
                            ),
                          ),
                        ),
                      const SizedBox(height: 12),
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: GlassCard(
                          radius: 22,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (recording)
                                VoiceRecordingStrip(
                                  elapsed: const Duration(seconds: 8),
                                  levels: _wave,
                                  onCancel: () => cancelled = true,
                                )
                              else
                                Row(
                                  children: [
                                    const Icon(Icons.attach_file),
                                    const SizedBox(width: 8),
                                    Expanded(child: Text(T('type_msg'))),
                                    IconButton.filled(
                                      onPressed: () {},
                                      icon: const Icon(Icons.mic_rounded),
                                    ),
                                  ],
                                ),
                              Text(
                                T(
                                  recording
                                      ? 'voice_note_release'
                                      : 'voice_note_hold',
                                ),
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        await t.runAsync(() async {
          final image =
              await (key.currentContext!.findRenderObject()
                      as RenderRepaintBoundary)
                  .toImage(pixelRatio: 2);
          final data = await image.toByteData(format: ui.ImageByteFormat.png);
          File(
            '/downloads/voice-notes-${recording ? 'record' : 'play'}-$lang.png',
          ).writeAsBytesSync(data!.buffer.asUint8List());
          image.dispose();
        });
        await t.tap(
          recording
              ? find.text(T('cancel'))
              : find.byTooltip(T('voice_note_pause')),
        );
        expect(recording ? cancelled : toggled, isTrue);
      });
    }
  }
}
