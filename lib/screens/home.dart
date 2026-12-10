import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../api.dart';
import '../widgets.dart';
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

/// زر مساعد دايرة العايم على الرئيسية: مربع جلي أخضر والعلامة في نصه،
/// بيتط مع الضغط وبيتمطط مع السحب ويرجع بسبرينج، والضغطة بتفتح الشات.
class AssistantButton extends StatelessWidget {
  const AssistantButton({super.key});
  static const double size = 62;
  @override
  Widget build(BuildContext context) {
    return JellyMotion(
      size: size,
      interactive: true,
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AiScreen())),
      child: const JellyCubeFace(size: size, accent: kAssistantCube),
    );
  }
}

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

/// زر مساعد دايرة العايم على الرئيسية: الدايرة كلها قابلة للضغط، والضغطة بتفتح الشات على طول.

/// شكل زر المساعد نفسه (الدائرة الغامقة والنجمة) من غير أي حركة.
class AssistantMark extends StatelessWidget {
  const AssistantMark({super.key});
  @override
  Widget build(BuildContext context) => SizedBox(
        width: AssistantButton.size,
        height: AssistantButton.size,
        child: Material(
          color: kCardDark,
          shape: const CircleBorder(),
          elevation: 0,
          child: const Center(child: AiMark(size: 40)),
        ),
      );
}

class AssistantButton extends StatelessWidget {
  const AssistantButton({super.key});
  static const double size = 62;
  @override
  Widget build(BuildContext context) {
    return JellyMotion(
      size: size,
      interactive: true,
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AiScreen())),
      child: const AssistantMark(),
    );
  }
}
