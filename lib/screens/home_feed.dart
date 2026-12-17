import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'daily_verse.dart';
import '../api.dart';
import '../widgets.dart';
import 'search_all.dart';
import '../glass_theme.dart';
import 'daira_now.dart';
import 'ai.dart';
import 'challenges.dart';
import 'events.dart';
import 'football.dart';
import 'need.dart';
import 'groups.dart';
import 'places.dart';
import 'store.dart';
import 'people.dart';
import 'profile.dart';
import 'study_tab.dart';
import 'news.dart';
import '../strings.dart';

/// الرئيسية: الهيدر، مساعد دايرا، الأربع مربعات، يومك النهاردة، وتحدي الأسبوع.
/// كل الأرقام جايه من السيرفر، ومفيش بلوك بيظهر من غير بيانات حقيقية.
class HomeTab extends StatefulWidget {
  HomeTab({super.key});
  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  Map<String, dynamic>? sum;
  List<Map<String, dynamic>>? chals;
  Map<String, dynamic>? announcement;
  bool _annClosed = false;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final s = context.read<AppState>();
    try {
      final r = await s.api.homeSummary();
      if (mounted) setState(() => sum = r);
    } catch (_) {}
    try {
      final c = await s.api.myChallenges();
      if (mounted) setState(() => chals = c);
    } catch (_) {}
    // أحدث إعلان من لوحة الإدارة: يظهر فوق الرئيسية أول ما التطبيق يفتح.
    try {
      final p = await s.api.posts();
      if (mounted) setState(() => announcement = p.isEmpty ? null : p.first);
    } catch (_) {}
  }

  void _go(Widget page) => Navigator.push(context, MaterialPageRoute(builder: (_) => page));

  static Map<int, String> get _days => {1: T('day_1'), 2: T('day_2'), 3: T('day_3'), 4: T('day_4'), 5: T('day_5'), 6: T('day_6'), 7: T('day_7')};

  String _when(Object? iso) {
    final t = DateTime.tryParse('$iso')?.toLocal();
    if (t == null) return '';
    final now = DateTime.now();
    final hm = hm12(t.hour, t.minute, arabicDigits: true);
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(t.year, t.month, t.day);
    if (day == today) return TP('today_at', {'t': hm});
    if (day == today.add(const Duration(days: 1))) return TP('tomorrow_at', {'t': hm});
    return '${_days[t.weekday] ?? ''} $hm';
  }

  /// إعلان مهم من لوحة الإدارة: كارت فوق الهيدر أول ما التطبيق يفتح،
  /// والقفل بيقفله للجلسة الحالية بس ويرجع تاني أول فتحة جاية.
  Widget _announcementCard(ThemeData t) {
    final a = announcement!;
    final body = '${a['body'] ?? ''}'.trim();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        radius: 18,
        tint: kMint,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(color: accentOn(context).withValues(alpha: .16), shape: BoxShape.circle),
              child: Icon(Icons.campaign_rounded, size: 16, color: accentOn(context)),
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(T('ann_visible_now'),
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: accentOn(context)))),
            InkWell(
              borderRadius: BorderRadius.circular(99),
              onTap: () => setState(() => _annClosed = true),
              child: Padding(padding: const EdgeInsets.all(4), child: Icon(Icons.close_rounded, size: 16, color: t.hintColor)),
            ),
          ]),
          const SizedBox(height: 8),
          Text('${a['title'] ?? ''}', style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
          if (body.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(body, style: TextStyle(fontSize: 13, height: 1.45, color: t.hintColor)),
          ],
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final t = Theme.of(context);
    final mins = (sum?['study_today'] as num?)?.toInt() ?? 0;
    final match = sum?['next_match'] as Map?;
    final event = sum?['next_event'] as Map?;
    final hour = DateTime.now().hour;
    final greeting = hour < 12 ? T('good_morning') : T('good_evening');

    final chal = (chals ?? []).cast<Map<String, dynamic>?>().firstWhere(
        (c) => ((c?['target_minutes'] as num?)?.toInt() ?? 0) > 0 && c?['my_done'] != true,
        orElse: () => null);

    Widget row(Widget dot, String title, String sub, String time, VoidCallback onTap) => InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 11),
            child: Row(children: [
              dot,
              const SizedBox(width: 11),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800)),
                const SizedBox(height: 3),
                Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11, color: t.hintColor, fontWeight: FontWeight.w400)),
              ])),
              const SizedBox(width: 8),
              Text(time, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
            ]),
          ),
        );

    Widget dot(Color c) => Container(width: 9, height: 9, decoration: BoxDecoration(color: c, shape: BoxShape.circle));

    // التلات شرائح في سطر واحد مهما ضاق العرض: كل واحدة بتاخد تلت المتاح،
    // والمحتوى بيتصغّر جوّاها لو احتاج، فمفيش لفّ ولا قص.
    Widget chip(String label, IconData? icon) => InkWell(
          borderRadius: BorderRadius.circular(99),
          onTap: () => _go(const AiScreen()),
          child: GlassCard(
            radius: 99,
            fill: GlassStyle.fillLite,
            padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 7),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                if (icon != null) ...[Icon(icon, size: 12, color: accentOn(context)), const SizedBox(width: 3)],
                Text(label, maxLines: 1, softWrap: false,
                    style: const TextStyle(fontSize: 11, height: 1.3, fontWeight: FontWeight.w700)),
              ]),
            ),
          ));

    return Scaffold(
      backgroundColor: Colors.transparent,
      // الخلفية بتغطي الشاشة كلها لتحت الشريط العايم، والحشو بيدخل جواها
      body: GlassBackground(child: SafeArea(child: RefreshIndicator(onRefresh: _load, child: ListView(padding: EdgeInsets.fromLTRB(16, 6, 16, gGlass.value ? 104 + 62 + 16 : 104), children: [

        if (announcement != null && !_annClosed) _announcementCard(t),

        // هيدر
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(greeting, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            const DailyVerseLine(),
          ])),
          const SizedBox(width: 8),
          InkWell(
            borderRadius: BorderRadius.circular(99),
            onTap: () => _go(const NewsTab()),
            child: GlassBlur(
                radius: 21,
                child: SizedBox(width: 42, height: 42, child: const Icon(Icons.notifications_none_rounded, size: 20))),
          ),
        ]),
        const SizedBox(height: 12),

        // بحث واحد في كل حاجة
        const HomeSearchBar(),
        const SizedBox(height: 14),

        // خمس دواير: كل واحدة بتفتح نفس الشاشة اللي كان بيفتحها المربع القديم
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _HomeCircle(Icons.event_rounded, T('events_word'), () => _go(const EventsTab())),
          _HomeCircle(Icons.storefront_rounded, T('store_word'), () => _go(const StoreScreen())),
          _HomeCircle(Icons.people_alt_rounded, T('my_friends'), () => _go(const PeopleScreen())),
          _HomeCircle(Icons.leaderboard_rounded, T('rank_word'), () => _go(const StudyRankScreen())),
          _HomeCircle(Icons.stars_rounded, T('your_points'), () => _go(const PointsLogScreen())),
        ]),
        const SizedBox(height: 14),

        // دايرتك دلوقتي: أرقام حقيقية من السيرفر + صور اللي شغالين
        DairaNowCard(now: sum?['now'] as Map?),
        const SizedBox(height: 14),

        GlassCard(
          padding: const EdgeInsets.all(14),
          tint: kMintText,
          child: Column(children: [
            Row(children: [
              Container(width: 42, height: 42, decoration: BoxDecoration(color: accentOn(context).withValues(alpha: .14), shape: BoxShape.circle),
                  child: Icon(Icons.auto_awesome_rounded, color: accentOn(context), size: 21)),
              const SizedBox(width: 11),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(T('ask_daira_assistant'), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                const SizedBox(height: 3),
                Text(T('assistant_intro'), maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11.5, color: t.hintColor, fontWeight: FontWeight.w400)),
              ])),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: chip(T('summarize_lesson'), Icons.summarize_rounded)),
              const SizedBox(width: 6),
              Expanded(child: chip(T('practice_qs'), Icons.quiz_rounded)),
              const SizedBox(width: 6),
              Expanded(child: chip(T('week_plan'), Icons.event_note_rounded)),
            ]),
          ]),
        ),
        const SizedBox(height: 12),

        // كرتين جنب بعض زي الرندر: فعاليات وناقصنا لعب
        Row(children: [
          _HomeWideCard(Icons.place_rounded, T('places'), () => _go(const PlacesScreen())),
          const SizedBox(width: 10),
          _HomeWideCard(Icons.person_add_alt_1_rounded, T('missing_players'), () => _go(const NeedListScreen())),
        ]),
        const SizedBox(height: 12),

        // يومك النهاردة
        GlassCard(
          padding: const EdgeInsets.fromLTRB(14, 13, 14, 4),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(T('your_day'), style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
            if (event != null) ...[
              const SizedBox(height: 2),
              row(dot(kPink), '${event['title'] ?? ''}', T('event_word'), _when(event['starts_at']), () => _go(const EventsTab())),
            ],
            if (match != null) ...[
              if (event != null) Divider(height: 1, color: t.dividerColor.withValues(alpha: .5)),
              row(dot(accentOn(context)), '${match['pitch'] ?? ''}', T('football_match'), _when(match['starts_at']), () => _go(const FootballTab())),
            ],
            if (event == null && match == null)
              Padding(padding: const EdgeInsets.symmetric(vertical: 14),
                child: Text(T('nothing_today'), style: TextStyle(fontSize: 12.5, color: t.hintColor))),
          ]),
        ),

        // تحدي الأسبوع (بيظهر بس لو فيه تحدي حقيقي شغال)
        if (chal != null) ...[
          const SizedBox(height: 12),
          Builder(builder: (c) {
            final target = (chal['target_minutes'] as num).toInt();
            final mine = (chal['my_minutes'] as num?)?.toInt() ?? 0;
            final pts = (chal['reward_points'] as num?)?.toInt() ?? (chal['points'] as num?)?.toInt();
            final title = '${chal['title'] ?? T('study_challenge_title')}';
            return InkWell(
              borderRadius: BorderRadius.circular(22),
              onTap: () => _go(const ChallengesScreen()),
              child: GlassCard(
                padding: const EdgeInsets.all(14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  // العنوان لوحده في سطره، والشارة ليها مكان محجوز جنب شريط
                  // التقدم، فمستحيل تغطي على العنوان مهما كان طويل.
                  Text(title, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 11),
                  Row(children: [
                    Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(99), child: LinearProgressIndicator(
                      value: (mine / target).clamp(0.0, 1.0), minHeight: 8,
                      backgroundColor: t.dividerColor.withValues(alpha: .5),
                      valueColor: AlwaysStoppedAnimation(accentOn(context))))),
                    if (pts != null && pts > 0) ...[
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(color: kPink.withValues(alpha: .16), borderRadius: BorderRadius.circular(99)),
                        child: Text(TP('plus_pts', {'n': arNum(pts)}), style: const TextStyle(fontSize: 11.5, height: 1.2, fontWeight: FontWeight.w800, color: kPink)),
                      ),
                    ],
                  ]),
                  const SizedBox(height: 7),
                  Text(TP('x_of_y_hours', {'a': arNum(mine ~/ 60), 'b': arNum(target ~/ 60)}),
                      style: TextStyle(fontSize: 11, color: t.hintColor, fontWeight: FontWeight.w500)),
                ]),
              ),
            );
          }),
        ],
      ])))),
    );
  }
}


/// مربع من مربعات الرئيسية: أربعة في صف لو العرض سِمح، واتنين في صف لو ضاق أو الخط كبر.
class QuickTileData {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const QuickTileData(this.icon, this.label, this.onTap);
}

class QuickTiles extends StatelessWidget {
  final List<QuickTileData> tiles;
  const QuickTiles({super.key, required this.tiles});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (c, cons) {
      final scale = MediaQuery.textScalerOf(c).scale(1);
      final four = cons.maxWidth >= 380 && scale <= 1.15;
      final cols = four ? 4 : 2;
      return GridView.count(
        crossAxisCount: cols, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 8, crossAxisSpacing: 8,
        childAspectRatio: four ? 0.78 : 2.1,
        children: [for (final t in tiles) _quickTile(context, t, !four)],
      );
    });
  }

  Widget _quickTile(BuildContext context, QuickTileData t, bool wide) {
    final box = Container(width: 42, height: 42,
        decoration: BoxDecoration(color: accentOn(context).withValues(alpha: .14), borderRadius: BorderRadius.circular(13)),
        child: Icon(t.icon, color: accentOn(context), size: 21));
    final label = Flexible(child: Text(t.label, maxLines: 2, overflow: TextOverflow.ellipsis,
        textAlign: wide ? TextAlign.start : TextAlign.center,
        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, height: 1.2)));
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: t.onTap,
      child: GlassCard(
        radius: 18,
        padding: EdgeInsets.symmetric(vertical: 10, horizontal: wide ? 10 : 4),
        child: wide
            ? Row(children: [box, const SizedBox(width: 10), label])
            : Column(mainAxisAlignment: MainAxisAlignment.center, children: [box, const SizedBox(height: 8), label]),
      ),
    );
  }
}

/// بار البحث في الرئيسية: نفس شكل بحث المحادثات بالظبط، وبيعمل شاشة بحث واحدة.
class HomeSearchBar extends StatelessWidget {
  const HomeSearchBar({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SearchAllScreen())),
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: t.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: gGlass.value ? Colors.white.withValues(alpha: 0.18) : Colors.transparent, width: 1.4),
        ),
        child: Row(children: [
          Icon(Icons.search_rounded, color: t.hintColor, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(T('search_all_hint'), style: TextStyle(color: t.hintColor, fontSize: 14))),
        ]),
      ),
    );
  }
}

/// دايرة من الخمس اللي تحت البحث: أيقونة في دايرة والاسم تحتها.
class _HomeCircle extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _HomeCircle(this.icon, this.label, this.onTap);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Column(children: [
          Container(width: 54, height: 54,
              decoration: BoxDecoration(color: cardColorOf(context), shape: BoxShape.circle),
              child: Icon(icon, color: accentOn(context), size: 23)),
          const SizedBox(height: 6),
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
        ]),
      ),
    );
  }
}

/// كارت عريض نص العرض: أيقونة واسم.
class _HomeWideCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _HomeWideCard(this.icon, this.label, this.onTap);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: GlassCard(
          radius: 18,
          padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 12),
          child: Row(children: [
            Container(width: 38, height: 38,
                decoration: BoxDecoration(color: accentOn(context).withValues(alpha: .14), borderRadius: BorderRadius.circular(12)),
                child: Icon(icon, size: 19, color: accentOn(context))),
            const SizedBox(width: 10),
            Expanded(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800))),
          ]),
        ),
      ),
    );
  }
}
