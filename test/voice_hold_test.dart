import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/screens/chat.dart';

Widget _wrap(Widget child) => MaterialApp(home: Scaffold(body: Center(child: child)));

void main() {
  testWidgets('a Tooltip inside a GestureDetector eats the long press', (tester) async {
    var fired = 0;
    await tester.pumpWidget(_wrap(GestureDetector(
      onLongPressStart: (_) => fired++,
      child: Tooltip(
        message: 'hold to record',
        child: Container(key: const Key('mic'), width: 44, height: 44, color: Colors.green),
      ),
    )));
    await tester.longPress(find.byKey(const Key('mic')));
    await tester.pump(const Duration(seconds: 1));
    expect(fired, 0, reason: 'Tooltip must be the one stealing the long press');
  });

  testWidgets('the same gesture without a Tooltip fires', (tester) async {
    var fired = 0;
    await tester.pumpWidget(_wrap(GestureDetector(
      behavior: HitTestBehavior.opaque,
      onLongPressStart: (_) => fired++,
      child: Container(key: const Key('mic'), width: 44, height: 44, color: Colors.green),
    )));
    await tester.longPress(find.byKey(const Key('mic')));
    await tester.pump(const Duration(seconds: 1));
    expect(fired, 1);
  });

  testWidgets('the real chat composer starts recording on a long press', (tester) async {
    var started = 0;
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(_wrap(ChatComposer(
      controller: controller,
      sending: false,
      hint: 'type a message',
      onPick: () {},
      onSend: () {},
      startVoice: () => started++,
      endVoice: () {},
      cancelVoice: () {},
    )));
    await tester.longPress(find.byIcon(Icons.mic_rounded));
    await tester.pump(const Duration(seconds: 1));
    expect(started, 1);
  });
}
