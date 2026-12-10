import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app/api.dart';
import 'package:app/glass_theme.dart';
import 'package:app/screens/group_info_v2.dart';
import '_harness.dart';

class _FakeApi extends Api {
  @override
  Future<Map<String, dynamic>> groupInfo(int cid) async => {
        'id': cid, 'name': 'غرفة مذاكرة رياضة ٢', 'member_count': 14, 'my_role': 'admin',
        'is_public': true, 'invite_code': 'DAIRA7', 'description': 'غرفة للمذاكرة الجماعية.',
        'media': const [], 'media_count': 6,
        'member_list': const [{'id': 'u1', 'name': 'أحمد مصطفى', 'role': 'admin'}],
      };
}
class _S extends AppState {
  final _f = _FakeApi();
  _S() { me = {'id': 'preview', 'name': 'عبدالرحمن'}; ready = true; }
  @override
  Api get api => _f;
}

void main() {
  testWidgets('probe', (tester) async {
    await loadPreviewFonts();
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final s = _S()..prefs = prefs;
    gGlass.value = true;
    await tester.pumpWidget(ChangeNotifierProvider<AppState>.value(value: s,
      child: MaterialApp(theme: harnessTheme(), locale: const Locale('ar'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: const [GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate, GlobalCupertinoLocalizations.delegate],
        home: const GroupInfoV2(convId: 1))));
    debugPrint('API: ' + (await s.api.groupInfo(1)).toString());
    for (var i = 0; i < 30; i++) { await tester.pump(const Duration(milliseconds: 100)); }
    debugPrint('EXC: ' + tester.takeException().toString());
    debugPrint('TEXTS: ' + tester.widgetList<Text>(find.byType(Text)).map((t) => t.data).where((x) => x != null).join(' | '));
  });
}
