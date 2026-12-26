// Mockup-only entrypoint for the study section. Not part of the shipped app.
// Build: flutter build web --release --target=lib/mockup_study.dart
// Open:  index.html?m=A  (study as its own bottom-nav tab)
//        index.html?m=B  (study as a section on the home screen)
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'widgets.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MockApp());
}

class MockApp extends StatelessWidget {
  const MockApp({super.key});
  @override
  Widget build(BuildContext context) {
    final m = Uri.base.queryParameters['m']?.toUpperCase() ?? 'A';
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate, GlobalCupertinoLocalizations.delegate],
      themeMode: ThemeMode.dark,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      builder: (context, child) => Directionality(textDirection: TextDirection.rtl, child: child ?? const SizedBox.shrink()),
      home: m == 'B' ? const MockHomeWithSection() : const MockStudyTab(),
    );
  }
}

// ---------------------------------------------------------------- shared bits

class _Spot {
  final String name, area, hours, meta;
  final bool wifi, quiet, free;
  final Color tint;
  const _Spot(this.name, this.area, this.hours, this.meta, this.tint, {this.wifi = true, this.quiet = true, this.free = false});
}

const _spots = <_Spot>[
  _Spot('كافيه النور', 'شارع البحر · المحلة', 'مفتوح لحد 12 بالليل', '٤ دقايق مشي', kSlate, wifi: true, quiet: false),
  _Spot('مكتبة الأمل', 'شارع الجيش · المحلة', 'مفتوح لحد 10 بالليل', '١٠ دقايق مشي', kPrimary),
  _Spot('سنتر الدراسي', 'ميدان المحطة · المحلة', 'مفتوح 24 ساعة', 'قريب منك', kAmber, free: true, quiet: false),
];

Widget _pill(String label, IconData icon, Color c, {bool on = true}) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(color: (on ? c : Colors.grey).withOpacity(0.16), borderRadius: BorderRadius.circular(9)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 13, color: on ? c : Colors.grey),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: on ? c : Colors.grey)),
      ]),
    );

class _TimerCard extends StatelessWidget {
  const _TimerCard();
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
        child: Column(children: [
          SizedBox(
            height: 168,
            width: 168,
            child: Stack(alignment: Alignment.center, children: [
              SizedBox(
                height: 168,
                width: 168,
                child: CircularProgressIndicator(value: 0.62, strokeWidth: 11, backgroundColor: kPrimary.withOpacity(0.14), valueColor: const AlwaysStoppedAnimation(kPrimary), strokeCap: StrokeCap.round),
              ),
              Column(mainAxisSize: MainAxisSize.min, children: [
                Text('25:40', style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800, color: t.colorScheme.onSurface, letterSpacing: 1)),
                const SizedBox(height: 2),
                Text('شغال دلوقتي', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: kSlate)),
              ]),
            ]),
          ),
          const SizedBox(height: 14),
          Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
            _stat(context, 'النهاردة', '45 دقيقة', kSlate),
            Container(width: 1, height: 30, color: Colors.white12),
            _stat(context, 'آخر 7 أيام', '6 ساعات', kPrimary),
            Container(width: 1, height: 30, color: Colors.white12),
            _stat(context, 'أطول جلسة', '1:40', kAmber),
          ]),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: kPrimary, padding: const EdgeInsets.symmetric(vertical: 15), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
              onPressed: () {},
              icon: const Icon(Icons.stop_rounded, size: 20),
              label: const Text('وقّف', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
            ),
          ),
          const SizedBox(height: 8),
          Text('الوقت بيتحسب على السيرفر', style: TextStyle(fontSize: 11.5, color: Colors.white38)),
        ]),
      ),
    );
  }

  Widget _stat(BuildContext context, String k, String v, Color c) => Column(children: [
        Text(v, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: c)),
        const SizedBox(height: 3),
        Text(k, style: const TextStyle(fontSize: 11, color: Colors.white54)),
      ]);
}

class _SpotCard extends StatelessWidget {
  final _Spot s;
  final bool compact;
  const _SpotCard(this.s, {this.compact = false});
  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(compact ? 11 : 14),
        child: Row(children: [
          Container(
            height: compact ? 44 : 52,
            width: compact ? 44 : 52,
            decoration: BoxDecoration(color: s.tint.withOpacity(0.16), borderRadius: BorderRadius.circular(14)),
            child: Icon(Icons.menu_book_rounded, color: s.tint, size: compact ? 20 : 24),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(s.name, style: TextStyle(fontSize: compact ? 14 : 15.5, fontWeight: FontWeight.w800), maxLines: 1, overflow: TextOverflow.ellipsis)),
                const Icon(Icons.star_rounded, size: 14, color: kAmber),
                const SizedBox(width: 2),
                Text('4.6', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Colors.white70)),
              ]),
              const SizedBox(height: 3),
              Text('${s.area} · ${s.hours}', style: const TextStyle(fontSize: 11.5, color: Colors.white54), maxLines: 1, overflow: TextOverflow.ellipsis),
              if (!compact) ...[
                const SizedBox(height: 7),
                Wrap(spacing: 6, runSpacing: 6, children: [
                  _pill('واي فاي', Icons.wifi_rounded, kSlate, on: s.wifi),
                  _pill('هادي', Icons.volume_off_rounded, kPrimary, on: s.quiet),
                  _pill('ببلاش', Icons.bolt_rounded, kAmber, on: s.free),
                  _pill(s.meta, Icons.near_me_rounded, kPink),
                ]),
              ],
            ]),
          ),
          if (compact) const Icon(Icons.chevron_left_rounded, size: 20, color: Colors.white38),
        ]),
      ),
    );
  }
}

// ---------------------------------------------------------------- mockup A

class MockStudyTab extends StatelessWidget {
  const MockStudyTab({super.key});
  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(14, 8, 14, 20), children: [
          Row(children: [
            Text('المذاكرة', style: s.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
            const Spacer(),
            _pill('3 أماكن فاتحة دلوقتي', Icons.schedule_rounded, kSlate),
          ]),
          const SizedBox(height: 4),
          const Text('مؤقت المذاكرة وأماكن المذاكرة في مكان واحد', style: TextStyle(fontSize: 12.5, color: Colors.white54)),
          const SizedBox(height: 14),
          const _TimerCard(),
          const SizedBox(height: 18),
          Row(children: [
            Text('أماكن المذاكرة', style: s.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
            const Spacer(),
            Text('الكل', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: kSlate)),
          ]),
          const SizedBox(height: 10),
          SizedBox(
            height: 34,
            child: ListView(scrollDirection: Axis.horizontal, children: [
              _pill('واي فاي', Icons.wifi_rounded, kSlate),
              const SizedBox(width: 6),
              _pill('كهرباء', Icons.power_rounded, kPrimary),
              const SizedBox(width: 6),
              _pill('هادي', Icons.volume_off_rounded, kPink),
              const SizedBox(width: 6),
              _pill('ببلاش', Icons.bolt_rounded, kAmber),
            ]),
          ),
          const SizedBox(height: 10),
          for (final sp in _spots) ...[_SpotCard(sp), const SizedBox(height: 10)],
        ]),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: 3,
        labelBehavior: NavigationDestinationLabelBehavior.onlyShowSelected,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.chat_bubble_outline_rounded), selectedIcon: Icon(Icons.chat_bubble_rounded), label: 'شات'),
          NavigationDestination(icon: Icon(Icons.groups_outlined), selectedIcon: Icon(Icons.groups_rounded), label: 'جروبات'),
          NavigationDestination(icon: Icon(Icons.sports_soccer_outlined), selectedIcon: Icon(Icons.sports_soccer_rounded), label: 'كورة'),
          NavigationDestination(icon: Icon(Icons.menu_book_outlined), selectedIcon: Icon(Icons.menu_book_rounded), label: 'المذاكرة'),
          NavigationDestination(icon: Icon(Icons.event_outlined), selectedIcon: Icon(Icons.event_rounded), label: 'فعاليات'),
          NavigationDestination(icon: Icon(Icons.campaign_outlined), selectedIcon: Icon(Icons.campaign_rounded), label: 'أخبار'),
          NavigationDestination(icon: Icon(Icons.person_outline_rounded), selectedIcon: Icon(Icons.person_rounded), label: 'حسابي'),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- mockup B

class MockHomeWithSection extends StatelessWidget {
  const MockHomeWithSection({super.key});
  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(14, 8, 14, 20), children: [
          Row(children: [
            Container(width: 40, height: 40, decoration: BoxDecoration(color: kPrimary.withOpacity(0.18), borderRadius: BorderRadius.circular(13)), child: const Icon(Icons.person_rounded, color: kPrimary, size: 21)),
            const SizedBox(width: 10),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('إزيك يا عبدالرحمن', style: s.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
              const Text('دايرا · المحلة الكبرى', style: TextStyle(fontSize: 11.5, color: Colors.white54)),
            ]),
            const Spacer(),
            Icon(Icons.notifications_none_rounded, color: Colors.white70, size: 22),
          ]),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: _mini(context, 'كورة', 'ماتش النهاردة 8 م', Icons.sports_soccer_rounded, kSlate)),
            const SizedBox(width: 10),
            Expanded(child: _mini(context, 'فعاليات', '3 فعاليات قريبة', Icons.event_rounded, kPink)),
          ]),
          const SizedBox(height: 14),
          // ---- the study section as a home-screen section
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: kAmber.withOpacity(0.16), borderRadius: BorderRadius.circular(11)),
                      child: const Icon(Icons.menu_book_rounded, color: kAmber, size: 18)),
                  const SizedBox(width: 9),
                  Text('المذاكرة', style: s.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                  const Spacer(),
                  Row(children: [
                    const Text('افتح', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: kSlate)),
                    const Icon(Icons.chevron_left_rounded, size: 18, color: kSlate),
                  ]),
                ]),
                const SizedBox(height: 11),
                Row(children: [
                  Expanded(child: _statBox('النهاردة', '45 دقيقة', kSlate)),
                  const SizedBox(width: 8),
                  Expanded(child: _statBox('جلسة شغالة', '25:40', kPrimary)),
                  const SizedBox(width: 8),
                  Expanded(child: _statBox('أماكن فاتحة', '3', kAmber)),
                ]),
                const SizedBox(height: 11),
                for (final sp in _spots.take(2)) ...[_SpotCard(sp, compact: true), const SizedBox(height: 7)],
              ]),
            ),
          ),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(child: _mini(context, 'جروبات', '4 جروبات جديدة', Icons.groups_rounded, kPrimary)),
            const SizedBox(width: 10),
            Expanded(child: _mini(context, 'أخبار', 'إعلان النادي', Icons.campaign_rounded, kAmber)),
          ]),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(13),
              child: Row(children: [
                Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: kSlate.withOpacity(0.16), borderRadius: BorderRadius.circular(11)),
                    child: const Icon(Icons.auto_awesome_rounded, color: kSlate, size: 18)),
                const SizedBox(width: 9),
                const Expanded(child: Text('اسأل المساعد عن أي حاجة في التطبيق', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700))),
                const Icon(Icons.chevron_left_rounded, size: 18, color: Colors.white38),
              ]),
            ),
          ),
        ]),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: 0,
        labelBehavior: NavigationDestinationLabelBehavior.onlyShowSelected,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: 'الرئيسية'),
          NavigationDestination(icon: Icon(Icons.chat_bubble_outline_rounded), selectedIcon: Icon(Icons.chat_bubble_rounded), label: 'شات'),
          NavigationDestination(icon: Icon(Icons.groups_outlined), selectedIcon: Icon(Icons.groups_rounded), label: 'جروبات'),
          NavigationDestination(icon: Icon(Icons.event_outlined), selectedIcon: Icon(Icons.event_rounded), label: 'فعاليات'),
          NavigationDestination(icon: Icon(Icons.campaign_outlined), selectedIcon: Icon(Icons.campaign_rounded), label: 'أخبار'),
          NavigationDestination(icon: Icon(Icons.person_outline_rounded), selectedIcon: Icon(Icons.person_rounded), label: 'حسابي'),
        ],
      ),
    );
  }

  Widget _statBox(String k, String v, Color c) => Container(
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
        decoration: BoxDecoration(color: c.withOpacity(0.12), borderRadius: BorderRadius.circular(12)),
        child: Column(children: [
          Text(v, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: c), maxLines: 1),
          const SizedBox(height: 3),
          Text(k, style: const TextStyle(fontSize: 10.5, color: Colors.white54), maxLines: 1),
        ]),
      );

  Widget _mini(BuildContext context, String title, String sub, IconData icon, Color c) => Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, color: c, size: 20),
            const SizedBox(height: 8),
            Text(title, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(sub, style: const TextStyle(fontSize: 11, color: Colors.white54), maxLines: 1, overflow: TextOverflow.ellipsis),
          ]),
        ),
      );
}
