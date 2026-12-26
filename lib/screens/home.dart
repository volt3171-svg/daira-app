import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../api.dart';
import '../push.dart';
import '../widgets.dart';
import '../glass_theme.dart';
import 'ai.dart';
import 'chats_list.dart';
import 'daira_tab.dart';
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
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkBan());
  }

  /// الحظر المؤقت: لو العضو متحظر، بيشوف رسالة واضحة بالسبب وباقي الوقت.
  Future<void> _checkBan() async {
    try {
      final b = await context.read<AppState>().api.myActiveBan();
      if (b.isEmpty || !mounted) return;
      final reason = '${b['reason'] ?? ''}'.trim();
      final until = DateTime.tryParse('${b['expires_at'] ?? ''}')?.toLocal();
      final ar = context.read<AppState>().lang != 'en';
      var left = '';
      if (until != null) {
        final d = until.difference(DateTime.now());
        final h = d.inHours, m = d.inMinutes % 60;
        left = ar
            ? (h > 0 ? '$h ساعة' + (m > 0 ? ' و$m دقيقة' : '') : '$m دقيقة')
            : (h > 0 ? '$h h' + (m > 0 ? ' $m min' : '') : '$m min');
      }
      final body =
          T('ban_body') +
          (reason.isEmpty ? '' : ' · ' + T('ban_reason') + reason) +
          (left.isEmpty ? '.' : '. ' + T('ban_back_in') + left + '.') +
          '\n\n' +
          T('ban_review');
      if (!mounted) return;
      await dairaAsk(
        context,
        context.read<AppState>(),
        title: T('ban_title'),
        body: body,
        okLabel: T('ok'),
        showCancel: false,
      );
    } catch (_) {}
  }

  void _onTab() {
    if (mounted) setState(() {});
  }

  /// وقت آخر ضغطة رجوع (للخروج بضغطتين).
  DateTime? _lastBack;

  /// ضغطتين على الرجوع = خروج. أول ضغطة توست، والتانية خلال ثانيتين بتقفل.
  void _onBack(bool didPop, Object? result) {
    if (didPop) return;
    final now = DateTime.now();
    if (_lastBack != null &&
        now.difference(_lastBack!) <= const Duration(seconds: 2)) {
      SystemNavigator.pop();
      return;
    }
    _lastBack = now;
    toast(context, T('press_back_again'));
  }

  @override
  void dispose() {
    gTab.removeListener(_onTab);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final tabs = [
      HomeTab(),
      ChatsTab2(),
      StudyTab(),
      DairaTab(),
      ProfileTab(push: widget.push),
    ];
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: _onBack,
      child: Scaffold(
      // المحتوى بيمشي تحت الشريط الزجاجي العايم، والشريط نفسه شفاف حواليه
      extendBody: true,
      body: Stack(
        children: [
          // محتوى الشاشات بيسيب ١٠٤ تحت زي ما ملف الستوري بيقول
          MediaQuery(
            data: MediaQuery.of(context).copyWith(
              padding: MediaQuery.of(
                context,
              ).padding.copyWith(bottom: GlassTabBar.contentPad),
              // الـScaffold اللي فوق أخد الكيبورد خلاص؛ لو سبناه في الـMediaQuery
              // كل تاب بيعمل Scaffold جوّه بيخصمه تاني، فالطول بيتلخبط والشاشة تتخنق.
              viewInsets: EdgeInsets.zero,
            ),
            child: IndexedStack(index: tab, children: tabs),
          ),
          if (tab == 0)
            Positioned(
              left: 16,
              bottom: GlassTabBar.totalHeight + 6,
              child: const AssistantButton(),
            ),
        ],
      ),
      bottomNavigationBar: floatingTabBar(context),
      ),
    );
  }
}

/// زر مساعد دايرا العايم على الرئيسية: مربع جلي أخضر والعلامة في نصه.
/// بيتط مع الضغط، بيتمطط ويميل مع السحب، وبيرجع بسبرينج. الضغطة بتفتح الشات.
class AssistantButton extends StatelessWidget {
  const AssistantButton({super.key});
  static const double size = 62;
  @override
  Widget build(BuildContext context) {
    return JellyMotion(
      size: size,
      interactive: true,
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const AiScreen()),
      ),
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
            child: SizedBox(
              width: size,
              height: size,
              child: Center(child: MarkGlyph(size: size * 0.62)),
            ),
          );
        },
      ),
    );
  }
}
