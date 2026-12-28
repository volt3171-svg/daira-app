import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../api.dart';
import '../glass_theme.dart';
import '../strings.dart';
import '../widgets.dart';

/// درس جديد: المستخدم يرفع PDF أو صورة الدرس، والمساعد يشرحه ويختبره.
class LessonScreen extends StatefulWidget {
  const LessonScreen({super.key});
  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends State<LessonScreen> {
  final title = TextEditingController();
  String? path;          // مسار الملف بعد الرفع
  String? kind;          // pdf | image
  String? fileName;
  bool busy = false;
  double progress = 0;
  String? error;

  @override
  void dispose() { title.dispose(); super.dispose(); }

  Future<void> _pick({required bool pdf}) async {
    setState(() => error = null);
    try {
      String? name;
      List<int>? bytes;
      if (pdf) {
        final r = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: ['pdf']);
        if (r.isEmpty) return;
        final f = r.first;
        final p = f.path;
        if (p == null) return;
        name = f.name;
        bytes = await File(p).readAsBytes();
      } else {
        final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1600, imageQuality: 88);
        if (x == null) return;
        name = x.name;
        bytes = await x.readAsBytes();
      }
      await _upload(name, bytes!);
    } catch (_) {
      if (mounted) setState(() => error = T('lesson_pick_failed'));
    }
  }

  Future<void> _upload(String name, List<int> bytes) async {
    final s = context.read<AppState>();
    setState(() { busy = true; progress = 0; });
    try {
      final isPdf = name.toLowerCase().endsWith('.pdf');
      final p = await s.api.uploadLessonBytes(name, Uint8List.fromList(bytes));
      setState(() {
        path = p;
        kind = isPdf ? 'pdf' : 'image';
        fileName = name;
        if (title.text.trim().isEmpty) {
          title.text = name.replaceAll(RegExp(r'\.(pdf|jpe?g|png|webp)$', caseSensitive: false), '');
        }
      });
    } catch (e) {
      if (mounted) setState(() => error = s.err(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _explain() async {
    final s = context.read<AppState>();
    final p = path;
    if (p == null) return;
    setState(() { busy = true; error = null; });
    try {
      final lesson = await s.api.lessonExplain(path: p, kind: kind ?? 'pdf', title: title.text.trim());
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => LessonResultScreen(lesson: lesson)),
      );
    } catch (e) {
      if (mounted) setState(() => error = s.err(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final t = Theme.of(context);
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(T('lesson_new')),
        actions: [
          TextButton(
            onPressed: () => _library(context),
            child: Text(T('lesson_library')),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: busy ? null : () => _showPick(context),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 16),
              decoration: BoxDecoration(
                color: accentOn(context).withValues(alpha: .06),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: accentOn(context).withValues(alpha: .45), width: 1.4),
              ),
              child: Column(children: [
                Container(
                  width: 54, height: 54,
                  decoration: BoxDecoration(color: accentOn(context).withValues(alpha: .16), borderRadius: BorderRadius.circular(18)),
                  child: Icon(path == null ? Icons.upload_rounded : Icons.check_rounded, color: accentOn(context)),
                ),
                const SizedBox(height: 12),
                Text(path == null ? T('lesson_upload') : (fileName ?? T('lesson_ready')),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                Text(path == null ? T('lesson_upload_hint') : T('lesson_ready_hint'),
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11.5, height: 1.6, color: t.hintColor)),
                if (busy && progress > 0 && progress < 1) ...[
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(value: progress, minHeight: 4),
                  ),
                ],
              ]),
            ),
          ),
          const SizedBox(height: 16),
          Text(T('lesson_name'), style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: t.hintColor)),
          const SizedBox(height: 6),
          TextField(
            controller: title,
            decoration: InputDecoration(hintText: T('lesson_name_hint'), border: OutlineInputBorder(borderRadius: BorderRadius.circular(16))),
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 52,
            child: FilledButton(
              onPressed: (busy || path == null) ? null : _explain,
              child: busy && progress == 0
                  ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4))
                  : Text(T('lesson_go'), style: const TextStyle(fontWeight: FontWeight.w800)),
            ),
          ),
          if (error != null) ...[
            const SizedBox(height: 10),
            Text(error!, style: const TextStyle(color: kPink, fontSize: 12.5)),
          ],
          const SizedBox(height: 10),
          Text(T('lesson_quota_note'), textAlign: TextAlign.center,
              style: TextStyle(fontSize: 10.5, color: t.hintColor)),
        ],
      ),
    );
  }

  /// مكتبتي: الدروس المحفوظة، والضغط عليها بيرجّع نفس الشرح والأسئلة.
  Future<void> _library(BuildContext context) async {
    final s = context.read<AppState>();
    List<Map<String, dynamic>> items = const [];
    try { items = await s.api.myLessons(); } catch (_) {}
    if (!context.mounted) return;
    await showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (c) => Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        decoration: glassCardDecoration(c, 24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 40, height: 4, decoration: BoxDecoration(color: Theme.of(c).dividerColor, borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 12),
          Text(T('lesson_library'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          if (items.isEmpty)
            Padding(padding: const EdgeInsets.symmetric(vertical: 22), child: Text(T('lesson_library_empty'), style: TextStyle(color: Theme.of(c).hintColor))),
          for (final it in items)
            ListTile(
              leading: const Icon(Icons.menu_book_rounded),
              title: Text('${it['title'] ?? ''}', maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Text('${it['source_kind'] == 'pdf' ? 'PDF' : T('lesson_image')} · ${qty((it['pages'] as num?)?.toInt() ?? 0)}'),
              onTap: () {
                Navigator.pop(c);
                Navigator.push(context, MaterialPageRoute(builder: (_) => LessonResultScreen(lesson: it)));
              },
            ),
        ]),
      ),
    );
  }

  Future<void> _showPick(BuildContext context) async {
    final pdf = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 22),
        decoration: glassCardDecoration(context, 24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(leading: const Icon(Icons.picture_as_pdf_rounded), title: Text(T('lesson_pdf')), onTap: () => Navigator.pop(context, true)),
          ListTile(leading: const Icon(Icons.image_outlined), title: Text(T('lesson_image')), onTap: () => Navigator.pop(context, false)),
        ]),
      ),
    );
    if (pdf == null || !mounted) return;
    await _pick(pdf: pdf);
  }
}

/// نتيجة الدرس: شرح + أفكار + أسئلة + نقاط ضعف، وحفظ في مكتبتي.
class LessonResultScreen extends StatefulWidget {
  const LessonResultScreen({super.key, required this.lesson});
  final Map<String, dynamic> lesson;
  @override
  State<LessonResultScreen> createState() => _LessonResultScreenState();
}

class _LessonResultScreenState extends State<LessonResultScreen> with SingleTickerProviderStateMixin {
  late final TabController tabs = TabController(length: 4, vsync: this);
  late Map<String, dynamic> lesson = widget.lesson;
  final answers = <int, String>{};
  Map<String, dynamic>? graded;
  bool busy = false;

  List get ideas => (lesson['ideas'] as List?) ?? const [];
  List get questions => (lesson['questions'] as List?) ?? const [];

  @override
  void dispose() { tabs.dispose(); super.dispose(); }

  Future<void> _grade() async {
    final s = context.read<AppState>();
    setState(() => busy = true);
    try {
      final list = questions.map((q) {
        final id = (q['id'] as num?)?.toInt() ?? 0;
        return {'id': id, 'answer': answers[id] ?? ''};
      }).toList();
      final r = await s.api.lessonGrade((lesson['id'] as num).toInt(), list);
      if (!mounted) return;
      setState(() => graded = r);
      tabs.animateTo(3);
    } catch (e) {
      if (mounted) toast(context, s.err(e), kind: ToastKind.error);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text('${lesson['title'] ?? ''}', maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
      body: Column(children: [
        TabBar(
          controller: tabs,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          labelColor: accentOn(context),
          unselectedLabelColor: t.hintColor,
          indicatorColor: accentOn(context),
          tabs: [
            Tab(text: T('lesson_tab_explain')),
            Tab(text: T('lesson_tab_ideas')),
            Tab(text: T('lesson_tab_questions')),
            Tab(text: T('lesson_tab_weak')),
          ],
        ),
        Expanded(child: TabBarView(controller: tabs, children: [
          _pad(Text('${lesson['explanation'] ?? ''}', style: const TextStyle(fontSize: 13.5, height: 1.9))),
          _pad(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (var i = 0; i < ideas.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${qty(i + 1)}. ', style: TextStyle(fontWeight: FontWeight.w800, color: accentOn(context))),
                  Expanded(child: Text('${ideas[i]}', style: const TextStyle(fontSize: 13.5, height: 1.8))),
                ]),
              ),
          ])),
          _pad(_questions(t)),
          _pad(_weak(t)),
        ])),
      ]),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
          child: Row(children: [
            Expanded(
              child: SizedBox(height: 48, child: OutlinedButton(
                onPressed: () async {
                  final s = context.read<AppState>();
                  await s.api.lessonSave((lesson['id'] as num).toInt());
                  if (context.mounted) toast(context, T('lesson_saved'), kind: ToastKind.done);
                },
                child: Text(T('lesson_save')),
              )),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: SizedBox(height: 48, child: FilledButton(
                onPressed: busy ? null : _grade,
                child: Text(T('lesson_grade'), style: const TextStyle(fontWeight: FontWeight.w800)),
              )),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _pad(Widget child) => ListView(padding: const EdgeInsets.fromLTRB(16, 14, 16, 20), children: [child]);

  Widget _questions(ThemeData t) {
    final res = (graded?['results'] as List?) ?? const [];
    bool? okFor(int id) {
      for (final r in res) {
        if ((r['id'] as num?)?.toInt() == id) return r['correct'] == true;
      }
      return null;
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      for (var i = 0; i < questions.length; i++) ...[
        Row(children: [
          Text('${T('lesson_q')} ${qty(i + 1)}', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: t.hintColor)),
          const Spacer(),
          if (okFor((questions[i]['id'] as num).toInt()) == true) const Icon(Icons.check_circle_rounded, size: 18, color: kSealGold),
          if (okFor((questions[i]['id'] as num).toInt()) == false) const Icon(Icons.cancel_rounded, size: 18, color: kPink),
        ]),
        const SizedBox(height: 4),
        Text('${questions[i]['q'] ?? ''}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, height: 1.6)),
        const SizedBox(height: 8),
        if ((questions[i]['options'] as List?)?.isNotEmpty == true)
          for (final o in (questions[i]['options'] as List))
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => setState(() => answers[(questions[i]['id'] as num).toInt()] = '$o'),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: answers[(questions[i]['id'] as num).toInt()] == '$o'
                        ? accentOn(context).withValues(alpha: .14)
                        : Theme.of(context).cardTheme.color,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: answers[(questions[i]['id'] as num).toInt()] == '$o'
                        ? accentOn(context).withValues(alpha: .5)
                        : Colors.transparent),
                  ),
                  child: Text('$o', style: const TextStyle(fontSize: 13)),
                ),
              ),
            )
        else
          TextField(
            onChanged: (v) => answers[(questions[i]['id'] as num).toInt()] = v,
            decoration: InputDecoration(hintText: T('lesson_open_hint'), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
          ),
        const SizedBox(height: 16),
      ],
    ]);
  }

  Widget _weak(ThemeData t) {
    final g = graded;
    if (g == null) {
      return Text(T('lesson_weak_empty'), style: TextStyle(fontSize: 12.5, height: 1.8, color: t.hintColor));
    }
    final weak = (g['weak'] as List?) ?? const [];
    final next = (g['next'] as List?) ?? const [];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('${qty((g['score'] as num?)?.toInt() ?? 0)} / ${qty((g['total'] as num?)?.toInt() ?? 0)}',
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
      const SizedBox(height: 12),
      Text(T('lesson_weak_title'), style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800)),
      const SizedBox(height: 6),
      for (final w in weak) Padding(padding: const EdgeInsets.only(bottom: 6), child: Text('• $w', style: const TextStyle(fontSize: 13, height: 1.7))),
      const SizedBox(height: 12),
      Text(T('lesson_next_title'), style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800)),
      const SizedBox(height: 6),
      for (final n in next) Padding(padding: const EdgeInsets.only(bottom: 6), child: Text('• $n', style: const TextStyle(fontSize: 13, height: 1.7))),
    ]);
  }
}
