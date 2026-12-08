import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../api.dart';
import '../widgets.dart';
import 'auth.dart';
import '../strings.dart';

/// شاشة الترحيب: بتظهر مرة واحدة لكل مستخدم بعد الدخول.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      backgroundColor: kBgDark,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 44, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const DairaMark(size: 134),
                const SizedBox(height: 30),
                Text(T('daira_friends'),
                    style: TextStyle(fontSize: 31, fontWeight: FontWeight.w800, color: kCream)),
                const SizedBox(height: 10),
                Text(T('study_play_circle'),
                    style: TextStyle(fontSize: 16, color: kCream.withValues(alpha: 0.55))),
                const SizedBox(height: 36),
                _WelcomeCard(title: T('study_with_friends'), sub: T('study_rooms_shared_timer')),
                const SizedBox(height: 20),
                _WelcomeCard(title: T('book_pitch'), sub: T('near_pitches_split')),
                const SizedBox(height: 20),
                _WelcomeCard(title: T('meet_people'), sub: T('private_invite_only')),
                const SizedBox(height: 28),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: kMint,
                      foregroundColor: kInk,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: () => s.markWelcomeSeen(),
                    child: Text(T('lets_start'),
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: kInk)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WelcomeCard extends StatelessWidget {
  final String title;
  final String sub;
  const _WelcomeCard({required this.title, required this.sub});
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        decoration: BoxDecoration(color: kCardDark, borderRadius: BorderRadius.circular(18)),
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontSize: 18.5, fontWeight: FontWeight.w800, color: kCream)),
              const SizedBox(height: 4),
              Text(sub, style: TextStyle(fontSize: 13.5, color: kCream.withValues(alpha: 0.55))),
            ],
          ),
        ),
      );
}
