import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../api.dart';
import '../widgets.dart';
import '../glass_theme.dart';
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
        child: LayoutBuilder(builder: (context, box) {
          return SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight),
              child: IntrinsicHeight(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Spacer(),
                      const Center(child: DairaMark(size: 108)),
                      const SizedBox(height: 22),
                      Center(child: Text(T('daira_friends'),
                          style: TextStyle(fontSize: 29, fontWeight: FontWeight.w800, color: kCream))),
                      const SizedBox(height: 8),
                      Center(child: Text(T('study_play_circle'),
                          style: TextStyle(fontSize: 15, color: kCream.withValues(alpha: 0.55)))),
                      const SizedBox(height: 26),
                      _WelcomeCard(title: T('study_with_friends'), sub: T('study_rooms_shared_timer')),
                      const SizedBox(height: 12),
                      _WelcomeCard(title: T('book_pitch'), sub: T('near_pitches_split')),
                      const SizedBox(height: 12),
                      _WelcomeCard(title: T('meet_people'), sub: T('private_invite_only')),
                      const SizedBox(height: 26),
                      SizedBox(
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
                      const Spacer(),
                    ],
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _WelcomeCard extends StatelessWidget {
  final String title;
  final String sub;
  const _WelcomeCard({required this.title, required this.sub});
  @override
  Widget build(BuildContext context) => GlassCard(
        radius: 18,
        normalColor: kCardDark,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(title, maxLines: 1, overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.start,
                  style: const TextStyle(fontSize: 17, height: 1.25, fontWeight: FontWeight.w800, color: kCream)),
              const SizedBox(height: 3),
              Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.start,
                  style: TextStyle(fontSize: 13, height: 1.3, color: kCream.withValues(alpha: 0.55))),
            ],
          ),
        ),
      );
}
