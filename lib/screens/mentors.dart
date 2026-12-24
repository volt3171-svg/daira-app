import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../api.dart';
import '../widgets.dart';
import '../strings.dart';
import '../glass_theme.dart';

/// المشرفين: ناس من المجتمع بتساعد في المواد، والطالب بيبعت طلب والمشرف بيقبل أو يعتذر.
class MentorsScreen extends StatefulWidget {
  const MentorsScreen({super.key});
  @override
  State<MentorsScreen> createState() => _MentorsScreenState();
}

class _MentorsScreenState extends State<MentorsScreen> {
  List<Map<String, dynamic>>? list;
  final _q = TextEditingController();
  bool busy = false;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final s = context.read<AppState>();
    try {
      final r = await s.api.mentors(q: _q.text.trim());
      if (mounted) setState(() => list = r);
    } catch (e) {
      if (mounted) {
        setState(() => list ??= []);
        toast(context, s.err(e), kind: ToastKind.error);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(
        title: Text(T('mentors_word')),
        actions: [
          IconButton(
            tooltip: T('my_requests'),
            icon: const Icon(Icons.inbox_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const MentorRequestsScreen()),
            ),
          ),
        ],
      ),
      floatingActionButton: GlassPillButton(
        onTap: busy ? null : () => _apply(),
        icon: Icons.volunteer_activism_outlined,
        label: T('become_mentor'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
            child: TextField(
              controller: _q,
              decoration: InputDecoration(
                hintText: T('search_subject_hint'),
                prefixIcon: Icon(Icons.search),
              ),
              onSubmitted: (_) => load(),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: load,
              child: list == null
                  ? const Center(child: DairaLoader())
                  : list!.isEmpty
                  ? ListView(
                      children: [
                        SizedBox(
                          height: 380,
                          child: EmptyState(
                            Icons.school_outlined,
                            T('no_mentors_yet'),
                          ),
                        ),
                      ],
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(12),
                      itemCount: list!.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (_, i) {
                        final m = list![i];
                        final tags =
                            (m['expertise'] as List?)?.cast<String>() ??
                            const <String>[];
                        return Card(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => MentorScreen(
                                    id: (m['id'] as num).toInt(),
                                  ),
                                ),
                              );
                              load();
                            },
                            child: Padding(
                              padding: const EdgeInsets.all(13),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Avatar(
                                        photo: m['photo'],
                                        name: '${m['name'] ?? ''}',
                                        size: 40,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              '${m['name'] ?? ''}',
                                              style: const TextStyle(
                                                fontSize: 15.5,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                            Text(
                                              '${m['headline'] ?? ''}',
                                              style: TextStyle(
                                                fontSize: 12.5,
                                                color: Theme.of(
                                                  context,
                                                ).hintColor,
                                              ),
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (m['pending'] == true)
                                        Icon(
                                          Icons.mark_email_read_outlined,
                                          size: 18,
                                          color: accentOn(context),
                                        ),
                                    ],
                                  ),
                                  if (tags.isNotEmpty)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 8),
                                      child: Wrap(
                                        spacing: 6,
                                        runSpacing: 6,
                                        children: [
                                          for (final t in tags.take(4))
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 9,
                                                    vertical: 3,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: accentOn(
                                                  context,
                                                ).withOpacity(0.16),
                                                borderRadius:
                                                    BorderRadius.circular(99),
                                              ),
                                              child: Text(
                                                t,
                                                style: TextStyle(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w600,
                                                  color: accentOn(context),
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  if (('${m['area'] ?? ''}${m['city'] ?? ''}')
                                      .isNotEmpty)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 6),
                                      child: Text(
                                        '${m['area'] ?? ''}${(m['city'] ?? '') != '' ? ' · ${m['city']}' : ''}',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: Theme.of(context).hintColor,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _apply() async {
    final s = context.read<AppState>();
    final hl = TextEditingController(),
        bio = TextEditingController(),
        exp = TextEditingController(),
        area = TextEditingController(),
        grade = TextEditingController();
    final ok = await showGlassSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (c) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(c).viewInsets.bottom),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  T('become_mentor'),
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  T('mentor_review_note'),
                  style: TextStyle(
                    fontSize: 12.5,
                    color: Theme.of(c).hintColor,
                  ),
                ),
                const SizedBox(height: 12),
                MentorApplyForm(
                  headline: hl,
                  bio: bio,
                  expertise: exp,
                  grade: grade,
                  area: area,
                  onSubmit: () => Navigator.pop(c, true),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (ok != true) return;
    if (hl.text.trim().length < 5) {
      if (mounted) toast(context, T('write_short_bio'), kind: ToastKind.error);
      return;
    }
    setState(() => busy = true);
    try {
      await s.api.applyMentor(
        headline: hl.text.trim(),
        bio: bio.text.trim(),
        expertise: exp.text
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList(),
        area: area.text.trim(),
        grade: grade.text.trim(),
      );
      if (mounted) toast(context, T('request_sent_admin'));
      load();
    } catch (e) {
      if (mounted) toast(context, s.err(e), kind: ToastKind.error);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
}

class MentorScreen extends StatefulWidget {
  const MentorScreen({super.key, required this.id});
  final int id;
  @override
  State<MentorScreen> createState() => _MentorScreenState();
}

class _MentorScreenState extends State<MentorScreen> {
  Map<String, dynamic>? m;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final s = context.read<AppState>();
    try {
      final r = await s.api.mentorDetail(widget.id);
      if (mounted) setState(() => m = r);
    } catch (e) {
      if (mounted) toast(context, s.err(e), kind: ToastKind.error);
    }
  }

  Future<void> _request() async {
    final s = context.read<AppState>();
    final ctl = TextEditingController();
    final ok = await dairaAsk(
      context,
      s,
      title: T('mentor_send_request'),
      child: TextField(
        controller: ctl,
        maxLines: 3,
        maxLength: 400,
        decoration: InputDecoration(hintText: T('help_with_what')),
      ),
      okLabel: T('ai_send'),
    );
    if (ok != true) return;
    setState(() => busy = true);
    try {
      await s.api.requestMentor(widget.id, ctl.text.trim());
      if (mounted) toast(context, T('request_sent_mentor'));
      load();
    } catch (e) {
      if (mounted) toast(context, s.err(e), kind: ToastKind.error);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _edit() async {
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => MentorEditScreen(d: m!)),
    );
    if (ok == true) load();
  }

  Future<void> _remove() async {
    final s = context.read<AppState>();
    final ok = await dairaAsk(
      context,
      s,
      title: T('mentor_delete'),
      body: T('mentor_delete_q'),
      okLabel: T('delete_word'),
      danger: true,
    );
    if (ok != true) return;
    setState(() => busy = true);
    try {
      await s.api.mentorDelete();
      if (mounted) {
        toast(context, T('mentor_deleted'), kind: ToastKind.done);
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) toast(context, s.err(e), kind: ToastKind.error);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final d = m;
    if (d == null)
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: DairaLoader()),
      );
    final tags = (d['expertise'] as List?)?.cast<String>() ?? const <String>[];
    final req = d['my_request'] as Map?;
    final st = req?['status'];
    return Scaffold(
      appBar: AppBar(title: Text('${d['name'] ?? ''}')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Avatar(photo: d['photo'], name: '${d['name'] ?? ''}', size: 58),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${d['name'] ?? ''}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '${d['headline'] ?? ''}',
                      style: TextStyle(
                        fontSize: 13,
                        color: Theme.of(context).hintColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (tags.isNotEmpty)
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final t in tags)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: accentOn(context).withOpacity(0.16),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      t,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: accentOn(context),
                      ),
                    ),
                  ),
              ],
            ),
          if (('${d['grade'] ?? ''}${d['area'] ?? ''}').isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                '${d['grade'] ?? ''}${(d['grade'] ?? '') != '' ? ' · ' : ''}${d['area'] ?? ''}${(d['city'] ?? '') != '' ? ' · ${d['city']}' : ''}',
                style: TextStyle(
                  fontSize: 12.5,
                  color: Theme.of(context).hintColor,
                ),
              ),
            ),
          if (('${d['bio'] ?? ''}').isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Text('${d['bio']}', style: const TextStyle(height: 1.5)),
            ),
          const SizedBox(height: 20),
          if (d['mine'] == true) ...[
            Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: accentOn(context).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                T('your_account'),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: busy ? null : _edit,
                    icon: const Icon(Icons.edit_rounded, size: 18),
                    label: Text(T('edit_word')),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: busy ? null : _remove,
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      size: 18,
                      color: kDanger,
                    ),
                    label: Text(
                      T('mentor_delete'),
                      style: const TextStyle(color: kDanger, fontSize: 13),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: kDanger,
                      side: BorderSide(color: kDanger.withValues(alpha: 0.55)),
                    ),
                  ),
                ),
              ],
            ),
          ] else if (st == 'pending')
            FilledButton.tonal(
              onPressed: null,
              child: Text(T('request_waiting_mentor')),
            )
          else if (st == 'accepted')
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: accentOn(context).withOpacity(0.14),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Icon(Icons.check_circle_outline, color: accentOn(context)),
                  SizedBox(width: 8),
                  Expanded(child: Text(T('mentor_accepted'))),
                ],
              ),
            )
          else
            FilledButton.icon(
              onPressed: busy ? null : _request,
              icon: const Icon(Icons.send_outlined),
              label: Text(T('ask_help')),
            ),
          if (st == 'declined')
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                T('mentor_declined'),
                style: TextStyle(
                  fontSize: 12.5,
                  color: Theme.of(context).hintColor,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class MentorRequestsScreen extends StatefulWidget {
  const MentorRequestsScreen({super.key});
  @override
  State<MentorRequestsScreen> createState() => _MentorRequestsScreenState();
}

class _MentorRequestsScreenState extends State<MentorRequestsScreen> {
  Map<String, dynamic>? d;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final s = context.read<AppState>();
    try {
      final r = await s.api.myMentorRequests();
      if (mounted) setState(() => d = r);
    } catch (e) {
      if (mounted) toast(context, s.err(e), kind: ToastKind.error);
    }
  }

  String _label(String st) => switch (st) {
    'pending' => T('waiting'),
    'accepted' => T('accepted_word'),
    'declined' => T('decline'),
    'done' => T('ch_closed'),
    'cancelled' => T('b_cancelled'),
    _ => st,
  };

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final mine = (d?['as_student'] as List?)?.cast<Map>() ?? const [];
    final inbox = (d?['as_mentor'] as List?)?.cast<Map>() ?? const [];
    final isMentor = d?['my_mentor'] != null;
    return DefaultTabController(
      length: isMentor ? 2 : 1,
      child: Scaffold(
        appBar: AppBar(
          title: Text(T('mentor_requests')),
          bottom: TabBar(
            tabs: [
              Tab(text: T('my_requests')),
              if (isMentor) Tab(text: T('my_requests_in')),
            ],
          ),
        ),
        body: d == null
            ? const Center(child: DairaLoader())
            : TabBarView(
                children: [
                  _list(mine, false),
                  if (isMentor) _list(inbox, true),
                ],
              ),
      ),
    );
  }

  Widget _list(List<Map> rows, bool asMentor) => RefreshIndicator(
    onRefresh: load,
    child: rows.isEmpty
        ? ListView(
            children: [
              SizedBox(
                height: 380,
                child: EmptyState(
                  Icons.inbox_outlined,
                  asMentor ? T('no_requests_got') : T('no_requests_sent'),
                ),
              ),
            ],
          )
        : ListView.separated(
            padding: const EdgeInsets.all(12),
            itemCount: rows.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (_, i) {
              final r = rows[i];
              final st = '${r['status']}';
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(13),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Avatar(
                            photo: r['photo'],
                            name: '${r[asMentor ? 'student' : 'mentor'] ?? ''}',
                            size: 34,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${r[asMentor ? 'student' : 'mentor'] ?? ''}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: accentOn(context).withOpacity(0.16),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              _label(st),
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: accentOn(context),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if ((r['headline'] ?? '') != '')
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            '${r['headline']}',
                            style: TextStyle(
                              fontSize: 12,
                              color: Theme.of(context).hintColor,
                            ),
                          ),
                        ),
                      if (('${r['message'] ?? ''}').isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            '${r['message']}',
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                      if (asMentor && st == 'pending')
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Row(
                            children: [
                              FilledButton(
                                onPressed: () =>
                                    _respond((r['id'] as num).toInt(), true),
                                child: Text(T('accept_word')),
                              ),
                              const SizedBox(width: 8),
                              OutlinedButton(
                                onPressed: () =>
                                    _respond((r['id'] as num).toInt(), false),
                                child: Text(T('decline')),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
  );

  Future<void> _respond(int id, bool accept) async {
    final s = context.read<AppState>();
    try {
      await s.api.respondMentorRequest(id, accept);
      load();
    } catch (e) {
      if (mounted) toast(context, s.err(e), kind: ToastKind.error);
    }
  }
}

/// حقول التقديم كمشرف: كل حقل بلوك لوحده، اللابل فوقه، والعدّاد تحته على الشمال.
class MentorApplyForm extends StatelessWidget {
  final TextEditingController headline;
  final TextEditingController bio;
  final TextEditingController expertise;
  final TextEditingController grade;
  final TextEditingController area;
  final VoidCallback onSubmit;
  final String? submitLabel;
  const MentorApplyForm({
    super.key,
    required this.headline,
    required this.bio,
    required this.expertise,
    required this.grade,
    required this.area,
    required this.onSubmit,
    this.submitLabel,
  });

  Widget _field(
    BuildContext c,
    TextEditingController ctl,
    String label, {
    String? hint,
    int? maxLength,
    int minLines = 1,
    TextInputType? keyboard,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 7),
          TextField(
            controller: ctl,
            minLines: minLines,
            maxLines: minLines > 1 ? null : 1,
            maxLength: maxLength,
            keyboardType:
                keyboard ??
                (minLines > 1 ? TextInputType.multiline : TextInputType.text),
            textAlignVertical: TextAlignVertical.top,
            style: const TextStyle(fontSize: 15, height: 1.6),
            decoration: InputDecoration(
              hintText: hint,
              isDense: false,
              // العدّاد جوه الحقل نفسه، تحت على الشمال، صغير وهادي
              counter: maxLength == null
                  ? null
                  : ValueListenableBuilder<TextEditingValue>(
                      valueListenable: ctl,
                      builder: (_, v, __) => Text(
                        '${v.text.characters.length}/$maxLength',
                        textDirection: TextDirection.ltr,
                        style: TextStyle(
                          fontSize: 11,
                          color: Theme.of(c).hintColor.withValues(alpha: 0.85),
                        ),
                      ),
                    ),
              contentPadding: EdgeInsets.fromLTRB(
                16,
                minLines > 1 ? 14 : 15,
                16,
                maxLength == null ? (minLines > 1 ? 14 : 15) : 6,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _field(
          context,
          headline,
          T('short_line'),
          hint: T('example_teacher'),
          maxLength: 90,
        ),
        _field(
          context,
          bio,
          T('bio_word'),
          hint: T('write_experience'),
          maxLength: 800,
          minLines: 4,
        ),
        _field(
          context,
          expertise,
          T('subjects_help'),
          hint: T('subjects_hint'),
        ),
        _field(
          context,
          grade,
          T('stage'),
          hint: T('example_third_sec'),
          maxLength: 60,
        ),
        _field(
          context,
          area,
          T('place_area'),
          hint: T('example_mahalla'),
          maxLength: 60,
        ),
        const SizedBox(height: 4),
        FilledButton(
          onPressed: onSubmit,
          child: Text(submitLabel ?? T('plus_send')),
        ),
      ],
    );
  }
}

/// تعديل بيانات المشرف من صفحته.
class MentorEditScreen extends StatefulWidget {
  const MentorEditScreen({super.key, required this.d});
  final Map<String, dynamic> d;
  @override
  State<MentorEditScreen> createState() => _MentorEditScreenState();
}

class _MentorEditScreenState extends State<MentorEditScreen> {
  late final headline = TextEditingController(
    text: '${widget.d['headline'] ?? ''}',
  );
  late final bio = TextEditingController(text: '${widget.d['bio'] ?? ''}');
  late final expertise = TextEditingController(
    text: ((widget.d['expertise'] as List?)?.cast<String>() ?? const <String>[])
        .join(', '),
  );
  late final grade = TextEditingController(text: '${widget.d['grade'] ?? ''}');
  late final area = TextEditingController(text: '${widget.d['area'] ?? ''}');
  bool busy = false;

  Future<void> _save() async {
    final s = context.read<AppState>();
    setState(() => busy = true);
    try {
      await s.api.mentorUpdate(
        headline: headline.text.trim(),
        bio: bio.text.trim(),
        expertise: expertise.text
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList(),
        area: area.text.trim(),
        city: '${widget.d['city'] ?? ''}',
        grade: grade.text.trim(),
      );
      if (mounted) {
        toast(context, T('saved'), kind: ToastKind.done);
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) toast(context, s.err(e), kind: ToastKind.error);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(T('mentor_edit_title'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          MentorApplyForm(
            headline: headline,
            bio: bio,
            expertise: expertise,
            grade: grade,
            area: area,
            submitLabel: T('save'),
            onSubmit: busy ? () {} : _save,
          ),
        ],
      ),
    );
  }
}
