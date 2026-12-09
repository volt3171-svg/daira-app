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
      body: Stack(children: [
        IndexedStack(index: tab, children: tabs),
        if (tab == 0) const Positioned(right: 16, bottom: 16, child: AssistantButton()),
      ]),
      bottomNavigationBar: DairaNavBar(
        index: tab,
        onSelect: (i) => setState(() => tab = i),
        items: [
          DairaNavItem(icon: Icons.home_outlined, selectedIcon: Icons.home_rounded, label: T('home_word')),
          DairaNavItem(icon: Icons.chat_bubble_outline_rounded, selectedIcon: Icons.chat_bubble_rounded, label: T('chat_word'), badge: s.unreadTotal),
          DairaNavItem(icon: Icons.menu_book_outlined, selectedIcon: Icons.menu_book_rounded, label: T('ev_study')),
          DairaNavItem(icon: Icons.sports_soccer_outlined, selectedIcon: Icons.sports_soccer_rounded, label: T('football')),
          DairaNavItem(icon: Icons.person_outline_rounded, selectedIcon: Icons.person_rounded, label: T('profile')),
        ],
      ),
    );
  }
}

/// زر مساعد دايرة العايم على الرئيسية: الدايرة كلها قابلة للضغط، والضغطة بتفتح الشات على طول.
class AssistantButton extends StatelessWidget {
  const AssistantButton({super.key});
  static const double size = 62;
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Material(
        color: kCardDark,
        shape: const CircleBorder(),
        elevation: 3,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AiScreen())),
          child: const Center(child: AiMark(size: 40)),
        ),
      ),
    );
  }
}
