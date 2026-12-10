import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../api.dart';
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
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int tab = 0;
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final tabs = [HomeTab(), ChatsTab2(), StudyTab(), FootballTab(), ProfileTab()];
    // لون خلفية الوضع الحالي، الستارة بتدوب فيه
    final fadeBase = gGlass.value ? const Color(0xFF070B0D) : const Color(0xFF111620);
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
        // ستارة تدرّج في آخر الشاشة: أي كارت لسه بيتحرك تحت الشريط العايم
        // بيدوب في الخلفية بدل ما يبان مقطوع بحرف حاد. اللون بيتبع لون
        // خلفية الوضع الحالي عشان مايبانش فرق بين اللونين.
        Positioned(
          left: 0, right: 0, bottom: 0,
          height: GlassTabBar.totalHeight + 52,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    fadeBase.withValues(alpha: 0),
                    fadeBase,
                  ],
                  stops: const [0.0, 0.85],
                ),
              ),
            ),
          ),
        ),
        if (tab == 0)
          Positioned(right: 16, bottom: GlassTabBar.totalHeight + 6, child: const AssistantButton()),
      ]),
      bottomNavigationBar: GlassTabBar(
        index: tab,
        onSelect: (i) => setState(() => tab = i),
        items: [
          GlassTabItem(icon: Icons.home_outlined, activeIcon: Icons.home_rounded, label: T('home_word')),
          GlassTabItem(icon: Icons.chat_bubble_outline_rounded, activeIcon: Icons.chat_bubble_rounded, label: T('chat_word'), badge: s.unreadTotal),
          GlassTabItem(icon: Icons.menu_book_outlined, activeIcon: Icons.menu_book_rounded, label: T('ev_study')),
          GlassTabItem(icon: Icons.sports_soccer_outlined, activeIcon: Icons.sports_soccer, label: T('football')),
          GlassTabItem(icon: Icons.person_outline_rounded, activeIcon: Icons.person_rounded, label: T('profile')),
        ],
      ),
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
          return GlassBlur(
            radius: size / 2,
            fill: 0.10,
            child: SizedBox(width: size, height: size, child: Center(child: MarkGlyph(size: size * 0.62))),
          );
        },
      ),
    );
  }
}
