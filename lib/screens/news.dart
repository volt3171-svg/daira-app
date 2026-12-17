import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../api.dart';
import '../widgets.dart';

class NewsTab extends StatefulWidget {
  const NewsTab({super.key});
  @override
  State<NewsTab> createState() => _NewsTabState();
}

class _NewsTabState extends State<NewsTab> {
  List<dynamic>? posts;
  @override
  void initState() {
    super.initState();
    load();
    context.read<AppState>().events.stream.listen((e) { if (e['type'] == 'post' && mounted) load(); });
  }
  Future<void> load() async {
    try { final r = await context.read<AppState>().api.posts(); if (mounted) setState(() => posts = r); } catch (_) { if (mounted) setState(() => posts ??= []); }
  }
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      extendBody: true,
      bottomNavigationBar: floatingTabBar(context),
      appBar: AppBar(title: Text(s.t('news'))),
      body: RefreshIndicator(onRefresh: load, child: posts == null ? const Center(child: DairaLoader())
        : posts!.isEmpty ? ListView(children: [SizedBox(height: 420, child: EmptyState(Icons.campaign_outlined, s.t('no_news')))])
        : ListView.separated(padding: const EdgeInsets.fromLTRB(12, 12, 12, kTabBarListPad), itemCount: posts!.length, separatorBuilder: (_, __) => const SizedBox(height: 10), itemBuilder: (_, i) {
          final p = posts![i];
          return Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: accentOn(context).withOpacity(0.2), borderRadius: BorderRadius.circular(12)), child: Icon(Icons.campaign_rounded, color: accentOn(context), size: 20)),
              const SizedBox(width: 10), Text(s.t('app'), style: const TextStyle(fontWeight: FontWeight.w700)), const Spacer(),
              Text(fmtTime(p['created_at'], full: true), style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor)),
            ]),
            const SizedBox(height: 12), Text(p['title'], style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6), Text(p['body'], style: const TextStyle(fontSize: 15, height: 1.5)),
          ])));
        })),
    );
  }
}
