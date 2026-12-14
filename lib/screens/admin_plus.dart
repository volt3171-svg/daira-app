import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../api.dart';
import '../widgets.dart';

/// إدارة البلص والنقط: مراجعة طلبات الاشتراك، وزيادة أو خصم نقاط لأي حساب.
/// الشاشة دي للسوبر أدمن بس، والصلاحية بتتحاسب على السيرفر كمان.
class AdminPlusScreen extends StatefulWidget {
  const AdminPlusScreen({super.key});
  @override
  State<AdminPlusScreen> createState() => _AdminPlusScreenState();
}

class _AdminPlusScreenState extends State<AdminPlusScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 3, vsync: this);
  List<Map<String, dynamic>>? reqs;
  bool loading = true;
  String filter = 'pending';
  final Set<int> busy = {};

  @override
  void initState() { super.initState(); load(); }

  @override
  void dispose() { _tabs.dispose(); super.dispose(); }

  Future<void> load() async {
    final s = context.read<AppState>();
    setState(() => loading = true);
    try {
      final r = await s.api.adminPlusRequests(status: filter);
      if (mounted) setState(() { reqs = r; loading = false; });
    } catch (e) {
      if (mounted) { setState(() => loading = false); toast(context, s.err(e), kind: ToastKind.error); }
    }
  }

  Future<void> _approve(Map<String, dynamic> r) async {
    final s = context.read<AppState>();
    final id = (r['id'] as num?)?.toInt();
    if (id == null) return;
    setState(() => busy.add(id));
    try {
      await s.api.adminPlusReview(id, 'approve');
      if (mounted) toast(context, s.t('adm_plus_done'), kind: ToastKind.done);
      await load();
    } catch (e) {
      if (mounted) toast(context, s.err(e), kind: ToastKind.error);
    } finally {
      if (mounted) setState(() => busy.remove(id));
    }
  }

  Future<void> _reject(Map<String, dynamic> r) async {
    final s = context.read<AppState>();
    final id = (r['id'] as num?)?.toInt();
    if (id == null) return;
    final ctl = TextEditingController();
    final note = await showDialog<String>(context: context, builder: (c) => AlertDialog(
      title: Text(s.t('adm_plus_reject')),
      content: TextField(controller: ctl, autofocus: true, maxLines: 2,
        decoration: InputDecoration(hintText: s.t('adm_plus_reason'))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: Text(s.t('cancel'))),
        FilledButton(onPressed: () => Navigator.pop(c, ctl.text.trim()), child: Text(s.t('adm_plus_reject'))),
      ],
    ));
    if (note == null) return;
    if (note.length < 2) { if (mounted) toast(context, s.t('adm_plus_reason'), kind: ToastKind.error); return; }
    setState(() => busy.add(id));
    try {
      await s.api.adminPlusReview(id, 'reject', note);
      if (mounted) toast(context, s.t('adm_plus_rejected'), kind: ToastKind.done);
      await load();
    } catch (e) {
      if (mounted) toast(context, s.err(e), kind: ToastKind.error);
    } finally {
      if (mounted) setState(() => busy.remove(id));
    }
  }

  String _money(AppState s, dynamic v) => '${v ?? ''} ${s.t('plus_egp')}';

  Widget _requestCard(AppState s, Map<String, dynamic> r) {
    final t = Theme.of(context);
    final id = (r['id'] as num?)?.toInt() ?? 0;
    final kind = '${r['plan_kind'] ?? ''}';
    final method = '${r['method'] ?? ''}';
    final status = '${r['status'] ?? ''}';
    final proof = '${r['proof_path'] ?? ''}'.trim();
    final pending = status == 'pending';
    final who = '${r['name'] ?? ''}';
    final uname = '${r['username'] ?? ''}'.trim();
    final st = s.t(status == 'approved' ? 'adm_plus_approved' : status == 'rejected' ? 'adm_plus_rejected_word' : 'adm_plus_pending');
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(uname.isEmpty ? who : '$who · @$uname',
                maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800)),
              const SizedBox(height: 3),
              Text('${s.t(kind == 'quarterly' ? 'plus_quarterly' : 'plus_monthly')} · ${_money(s, r['amount'])} · '
                  '${s.t(method == 'instapay' ? 'plus_instapay' : 'plus_vodafone')}',
                style: TextStyle(fontSize: 12, color: t.hintColor)),
            ])),
            if (!pending) Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(color: t.hintColor.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(99)),
              child: Text(st, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: t.hintColor)),
            ),
          ]),
          const SizedBox(height: 8),
          InkWell(
            onTap: () async {
              final ref = '${r['ref'] ?? ''}';
              await Clipboard.setData(ClipboardData(text: ref));
              if (mounted) toast(context, s.t('copied'), kind: ToastKind.done);
            },
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.tag_rounded, size: 14, color: t.hintColor),
              const SizedBox(width: 4),
              Text('${r['ref'] ?? ''}', textDirection: TextDirection.ltr,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
              const SizedBox(width: 5),
              Icon(Icons.copy_rounded, size: 12, color: t.hintColor),
            ]),
          ),
          if (proof.isNotEmpty) Padding(
            padding: const EdgeInsets.only(top: 8),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 220),
                child: SignedImage(bucket: 'proofs', path: proof, cacheWidth: 600, fit: BoxFit.scaleDown,
                  fallback: SizedBox(height: 90, child: Center(child: Icon(Icons.image_outlined, color: t.hintColor)))),
              ),
            ),
          ),
          if ('${r['note'] ?? ''}'.trim().isNotEmpty) Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text('${r['note']}', style: TextStyle(fontSize: 12, color: t.hintColor)),
          ),
          if (pending) Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Row(children: [
              Expanded(child: FilledButton(
                onPressed: busy.contains(id) ? null : () => _approve(r),
                child: busy.contains(id)
                    ? const BlockWait(size: 18)
                    : Text(s.t('adm_plus_approve')),
              )),
              const SizedBox(width: 8),
              Expanded(child: OutlinedButton(
                onPressed: busy.contains(id) ? null : () => _reject(r),
                child: Text(s.t('adm_plus_reject')),
              )),
            ]),
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final items = reqs ?? const <Map<String, dynamic>>[];
    return Scaffold(
      appBar: AppBar(
        title: Text(s.t('adm_plus_title')),
        bottom: TabBar(controller: _tabs, tabs: [
          Tab(text: s.t('adm_tab_requests')),
          Tab(text: s.t('adm_tab_points')),
          Tab(text: s.t('ann_tab')),
        ]),
      ),
      body: TabBarView(controller: _tabs, children: [
        Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
            child: Row(children: [
              for (final f in const ['pending', 'approved', 'all'])
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: ChoiceChip(
                    label: Text(s.t(f == 'pending' ? 'adm_plus_pending' : f == 'approved' ? 'adm_plus_approved' : 'adm_all')),
                    selected: filter == f,
                    onSelected: (_) { setState(() => filter = f); load(); },
                  ),
                ),
            ]),
          ),
          Expanded(child: loading
              ? const Center(child: DairaLoader())
              : RefreshIndicator(onRefresh: load, child: items.isEmpty
                  ? ListView(children: [Padding(padding: const EdgeInsets.symmetric(vertical: 44),
                      child: EmptyState(Icons.workspace_premium_outlined, s.t('adm_plus_empty')))])
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(12, 6, 12, 24),
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (_, i) => _requestCard(s, items[i]),
                    ))),
        ]),
        const _PointsTab(),
        const _AnnouncementTab(),
      ]),
    );
  }
}

/// تبويب النقط: تدوير على حساب، وبعدها زيادة أو خصم بسبب مكتوب.
class _PointsTab extends StatefulWidget {
  const _PointsTab();
  @override
  State<_PointsTab> createState() => _PointsTabState();
}

class _PointsTabState extends State<_PointsTab> {
  final q = TextEditingController();
  List<Map<String, dynamic>>? rows;
  bool loading = false;
  bool searched = false;

  @override
  void dispose() { q.dispose(); super.dispose(); }

  Future<void> _search() async {
    final s = context.read<AppState>();
    setState(() { loading = true; });
    try {
      final r = await s.api.adminListUsers(q.text.trim());
      if (mounted) setState(() { rows = r; loading = false; searched = true; });
    } catch (e) {
      if (mounted) { setState(() => loading = false); toast(context, s.err(e), kind: ToastKind.error); }
    }
  }

  Future<void> _adjust(Map<String, dynamic> u) async {
    final s = context.read<AppState>();
    final id = '${u['id'] ?? ''}';
    if (id.isEmpty) return;
    final delta = TextEditingController();
    final reason = TextEditingController();
    final ok = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
      title: Text('${u['name'] ?? ''}'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: delta, keyboardType: const TextInputType.numberWithOptions(signed: true),
          decoration: InputDecoration(hintText: s.t('adm_points_delta'))),
        const SizedBox(height: 10),
        TextField(controller: reason, maxLines: 2, decoration: InputDecoration(hintText: s.t('adm_points_reason'))),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: Text(s.t('cancel'))),
        FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(s.t('save'))),
      ],
    ));
    if (ok != true) return;
    final d = int.tryParse(delta.text.trim());
    if (d == null || d == 0 || reason.text.trim().length < 2) {
      if (mounted) toast(context, s.t('adm_points_bad'), kind: ToastKind.error);
      return;
    }
    try {
      final now = await s.api.adminAdjustPoints(id, d, reason.text.trim());
      if (mounted) toast(context, '${s.t('adm_points_now')} $now', kind: ToastKind.done);
      await _search();
    } catch (e) {
      if (mounted) toast(context, s.err(e), kind: ToastKind.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final t = Theme.of(context);
    final list = rows ?? const <Map<String, dynamic>>[];
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
        child: Row(children: [
          Expanded(child: TextField(
            controller: q,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _search(),
            decoration: InputDecoration(
              hintText: s.t('adm_points_search'),
              prefixIcon: const Icon(Icons.search_rounded, size: 20),
            ),
          )),
          const SizedBox(width: 8),
          FilledButton(onPressed: loading ? null : _search, child: Text(s.t('adm_search'))),
        ]),
      ),
      Expanded(child: loading
          ? const Center(child: DairaLoader())
          : list.isEmpty
              ? ListView(children: [Padding(padding: const EdgeInsets.symmetric(vertical: 44),
                  child: EmptyState(Icons.person_search_rounded, s.t(searched ? 'adm_points_none' : 'adm_points_hint')))])
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(12, 6, 12, 24),
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 6),
                  itemBuilder: (_, i) {
                    final u = list[i];
                    return Card(child: ListTile(
                      onTap: () => _adjust(u),
                      title: Text('${u['name'] ?? ''}', maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700)),
                      subtitle: Text('@${u['username'] ?? ''}', style: TextStyle(fontSize: 12, color: t.hintColor)),
                      trailing: Text('${u['points'] ?? 0}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                    ));
                  }),
        ),
    ]);
  }
}

/// تبويب الإعلان: السوبر أدمن بيكتب عنوان ونص، فيظهروا في الرئيسية لكل المستخدمين.
/// الإيقاف بيرجّع الإعلان من غير ما يتمسح، والمسح بشريط تأكيد.
class _AnnouncementTab extends StatefulWidget {
  const _AnnouncementTab();
  @override
  State<_AnnouncementTab> createState() => _AnnouncementTabState();
}

class _AnnouncementTabState extends State<_AnnouncementTab> {
  final _title = TextEditingController();
  final _body = TextEditingController();
  List<Map<String, dynamic>>? items;
  bool loading = true, publishing = false;
  final Set<int> busy = {};

  @override
  void initState() { super.initState(); _load(); }

  @override
  void dispose() { _title.dispose(); _body.dispose(); super.dispose(); }

  Future<void> _load() async {
    final s = context.read<AppState>();
    setState(() => loading = true);
    try {
      final r = await s.api.adminAnnouncements();
      if (mounted) setState(() { items = r; loading = false; });
    } catch (e) {
      if (mounted) { setState(() => loading = false); toast(context, s.err(e), kind: ToastKind.error); }
    }
  }

  Future<void> _publish() async {
    final s = context.read<AppState>();
    final title = _title.text.trim(), body = _body.text.trim();
    if (title.isEmpty || body.isEmpty) {
      toast(context, s.t('ann_required'), kind: ToastKind.error);
      return;
    }
    setState(() => publishing = true);
    try {
      await s.api.publishAnnouncement(title, body);
      if (!mounted) return;
      _title.clear();
      _body.clear();
      FocusScope.of(context).unfocus();
      toast(context, s.t('ann_published'), kind: ToastKind.done);
      await _load();
    } catch (e) {
      if (mounted) toast(context, s.err(e), kind: ToastKind.error);
    } finally {
      if (mounted) setState(() => publishing = false);
    }
  }

  Future<void> _toggle(Map<String, dynamic> a, bool v) async {
    final s = context.read<AppState>();
    final id = (a['id'] as num?)?.toInt();
    if (id == null) return;
    setState(() => busy.add(id));
    try {
      await s.api.setAnnouncementActive(id, v);
      if (mounted) setState(() => a['active'] = v);
    } catch (e) {
      if (mounted) toast(context, s.err(e), kind: ToastKind.error);
    } finally {
      if (mounted) setState(() => busy.remove(id));
    }
  }

  Future<void> _delete(Map<String, dynamic> a) async {
    final s = context.read<AppState>();
    final id = (a['id'] as num?)?.toInt();
    if (id == null) return;
    final ok = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
      content: Text('${a['title'] ?? ''}'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: Text(s.t('cancel'))),
        TextButton(onPressed: () => Navigator.pop(c, true), child: Text(s.t('delete'))),
      ],
    ));
    if (ok != true) return;
    setState(() => busy.add(id));
    try {
      await s.api.deleteAnnouncement(id);
      if (!mounted) return;
      toast(context, s.t('ann_deleted'), kind: ToastKind.done);
      await _load();
    } catch (e) {
      if (mounted) toast(context, s.err(e), kind: ToastKind.error);
    } finally {
      if (mounted) setState(() => busy.remove(id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final list = items ?? const <Map<String, dynamic>>[];
    return ListView(padding: const EdgeInsets.fromLTRB(12, 10, 12, 24), children: [
      TextField(controller: _title, maxLength: 120,
        decoration: InputDecoration(labelText: s.t('ann_title_field'), counterText: '', border: const OutlineInputBorder())),
      const SizedBox(height: 10),
      TextField(controller: _body, minLines: 3, maxLines: 6, maxLength: 1000,
        decoration: InputDecoration(labelText: s.t('ann_body_field'), counterText: '', alignLabelWithHint: true, border: const OutlineInputBorder())),
      const SizedBox(height: 10),
      FilledButton.icon(onPressed: publishing ? null : _publish,
        icon: const Icon(Icons.campaign_rounded), label: Text(s.t('ann_publish'))),
      const SizedBox(height: 18),
      Text(s.t('ann_list'), style: const TextStyle(fontWeight: FontWeight.w800)),
      const SizedBox(height: 6),
      if (loading) const Padding(padding: EdgeInsets.symmetric(vertical: 24), child: Center(child: DairaLoader()))
      else if (list.isEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 24), child: EmptyState(Icons.campaign_outlined, s.t('ann_empty')))
      else for (final a in list) Padding(padding: const EdgeInsets.only(bottom: 8), child: Card(child: Column(children: [
        ListTile(
          title: Text('${a['title'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text('${a['body'] ?? ''}', maxLines: 3, overflow: TextOverflow.ellipsis),
          trailing: busy.contains((a['id'] as num?)?.toInt())
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : IconButton(onPressed: () => _delete(a), icon: const Icon(Icons.delete_outline)),
        ),
        SwitchListTile(
          dense: true,
          title: Text(a['active'] == true ? s.t('ann_on') : s.t('ann_off'), style: const TextStyle(fontSize: 13)),
          value: a['active'] == true,
          onChanged: busy.contains((a['id'] as num?)?.toInt()) ? null : (v) => _toggle(a, v),
        ),
      ])))),
    ]);
  }
}
