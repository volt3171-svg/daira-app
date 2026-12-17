import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../api.dart';
import '../push.dart';
import '../widgets.dart';
import '../glass_theme.dart';
import 'ai.dart';
import 'chats_list.dart';
import 'football.dart';
import 'home_feed.dart';
import 'study_tab.dart';
import 'profile.dart';
import '../strings.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.push});
  final PushService? push;
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int get tab => gTab.value;

  @override
  void initState() {
    super.initState();
    gTab.addListener(_onTab);
  }

  void _onTab() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    gTab.removeListener(_onTab);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final tabs = [HomeTab(), ChatsTab2(), StudyTab(), FootballTab(), ProfileTab(push: widget.push)];
    return Scaffold(
      // المحتوى بيمشي تحت الشريط الزجاجي العايم، والشريط نفسه شفاف حواليه
      extendBody: true,
      body: Stack(children: [
        // محتوى الشاشات بيسيب ١٠٤ تحت زي ما ملف الستوري بيقول
        MediaQuery(
          data: MediaQuery.of(context).copyWith(
            padding: MediaQuery.of(context).padding.copyWith(bottom: GlassTabBar.contentPad),
          ),
          child: IndexedStack(index: tab, children: tabs),
        ),
        if (tab == 0)
          Positioned(left: 16, bottom: GlassTabBar.totalHeight + 6, child: const AssistantButton()),
      ]),
      bottomNavigationBar: floatingTabBar(context),
    );
  }
}

/// زر مساعد دايرة العايم على الرئيسية: مربع جلي أخضر والعلامة في نصه.
/// بيتط مع الضغط، بيتمطط ويميل مع السحب، وبيرجع بسبرينج. الضغطة بتفتح الشات.
class AssistantButton extends StatelessWidget {
  const AssistantButton({super.key});
  static const double size = 62;
  @override
  Widget build(BuildContext context) {
    return JellyMotion(
      size: size,
      interactive: true,
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AiScreen())),
      // في وضع الزجاج: نفس زجاج الشريط السفلي بضباب حقيقي ورا الزر،
      // والعلامة نفسها ما اتغيرتش. في الوضع العادي: المكعب الأخضر زي ما هو.
      child: ValueListenableBuilder<bool>(
        valueListenable: gGlass,
        builder: (c, glass, _) {
          if (!glass) return const AssistantFace(size: size);
          // شفاف زي باقي الزجاج: نفس الشدة المختارة، والشكل والحجم واللمعة زي ما هما.
          return GlassBlur(
            radius: size / 2,
            fill: GlassStyle.fill,
            sigma: GlassStyle.blurSigma,
            child: SizedBox(width: size, height: size, child: Center(child: MarkGlyph(size: size * 0.62))),
          );
        },
      ),
    );
  }
}
