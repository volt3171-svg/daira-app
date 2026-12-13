// معاينة الشاشة كاملة من برا على 360dp: «الناس» بالهيدر والتابات وقائمة أصحاب، وبعدها بنفس البحث مفتوح ونتايج.
import 'dart:io';
import 'dart:ui' as ui;
import 'package:app/api.dart';
import 'package:app/screens/people.dart';
import 'package:app/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import '_harness.dart';

Future<void> _shoot(WidgetTester t, String path) => t.runAsync(() async {
      final box = t.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
      final image = await box.toImage(pixelRatio: 2);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      File(path).writeAsBytesSync(png!.buffer.asUint8List());
      image.dispose();
    });

const _friends = [
  {'name': 'momo', 'username': 'abdo', 'city': 'المحلة'},
  {'name': 'عبود تاب', 'username': 'abdoahmed', 'city': 'سمنود'},
  {'name': 'ABDO', 'username': 'uls', 'city': 'المحلة الكبرى'},
  {'name': 'منة الله حسن', 'username': 'menna', 'city': 'طلخا'},
];

const _results = [
  {'name': 'عبد الرحمن محمد', 'username': 'abdulrahman_2010', 'city': 'المحلة', 'school': 'ثانوية عامة'},
  {'name': 'عبير سامي', 'username': 'abeer.s', 'city': 'سمنود'},
  {'name': 'أحمد عبد الله', 'username': 'ahmed_abdo', 'city': 'طلخا'},
];

Widget _btn(String label) => FilledButton.tonal(style: friendBtnStyle(), onPressed: () {}, child: Text(label));

class _PeopleShell extends StatefulWidget {
  const _PeopleShell({super.key, required this.searchOpen, required this.rows, required this.count});
  final bool searchOpen;
  final List<Widget> rows;
  final int count;
  @override
  State<_PeopleShell> createState() => _PeopleShellState();
}

class _PeopleShellState extends State<_PeopleShell> with SingleTickerProviderStateMixin {
  late final TabController tc =
      TabController(length: 2, vsync: this, initialIndex: widget.searchOpen ? 1 : 0);

  @override
  void dispose() {
    tc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      extendBody: true,
      bottomNavigationBar: floatingTabBar(context),
      appBar: AppBar(
        title: widget.searchOpen
            ? TextField(
                controller: TextEditingController(text: 'abdo'),
                decoration: InputDecoration(hintText: s.t('people_hint'), border: InputBorder.none, isDense: true),
              )
            : Text(s.t('people')),
        actions: [
          IconButton(icon: Icon(widget.searchOpen ? Icons.close_rounded : Icons.search_rounded), onPressed: () {}),
          const SizedBox(width: 4),
        ],
        bottom: TabBar(
          controller: tc,
          tabs: [
            Tab(text: 'الأصحاب (${widget.count})'),
            const Tab(text: 'دوّر على ناس'),
          ],
        ),
      ),
      body: ListView(padding: const EdgeInsets.fromLTRB(12, 12, 12, kTabBarListPad), children: widget.rows),
    );
  }
}

void main() {
  testWidgets('people screen full view at 360dp', (t) async {
    await loadPreviewFonts();
    t.view.physicalSize = const Size(360, 740);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);

    Widget wrap(Widget child) => RepaintBoundary(
          key: const ValueKey('shot'),
          child: ChangeNotifierProvider<AppState>.value(
            value: AppState(),
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: harnessTheme(),
              home: Directionality(textDirection: TextDirection.rtl, child: child),
            ),
          ),
        );

    await t.pumpWidget(wrap(_PeopleShell(
      key: const ValueKey('a'),
      searchOpen: false,
      count: _friends.length,
      rows: [
        for (final f in _friends)
          PersonRow(
            user: f,
            action: Row(mainAxisSize: MainAxisSize.min, children: const [
              Icon(Icons.chat_bubble_outline_rounded, color: kPrimary, size: 20),
              SizedBox(width: 14),
              Icon(Icons.person_remove_outlined, color: kPink, size: 20),
            ]),
          ),
      ],
    )));
    await t.pumpAndSettle();
    await _shoot(t, '/tmp/daira-people-full-a.png');

    await t.pumpWidget(wrap(_PeopleShell(
      key: const ValueKey('b'),
      searchOpen: true,
      count: _friends.length,
      rows: [for (final u in _results) PersonRow(user: u, action: _btn('أضف صاحب'))],
    )));
    await t.pumpAndSettle();
    await _shoot(t, '/tmp/daira-people-full-b.png');
  });
}
