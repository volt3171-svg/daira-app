import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api.dart';
import '../strings.dart';
import '../widgets.dart';

/// فلو الدرس على شكل شات مع مساعد دايرا: شرح، أفكار، سؤال في المرة،
/// رد صح/غلط، وفي الآخر رسالة نتيجة + حفظ في مكتبتي.
class LessonChatScreen extends StatefulWidget {
  const LessonChatScreen({super.key, required this.lesson});
  final Map<String, dynamic> lesson;
  @override
  State<LessonChatScreen> createState() => _LessonChatScreenState();
}

class _Msg {
  _Msg.assistant(this.text, {this.title, this.options}) : mine = false;
  _Msg.user(this.text) : title = null, options = null, mine = true;
  final String text;
  final String? title;
  final List<String>? options;
  final bool mine;
}

class _LessonChatScreenState extends State<LessonChatScreen> {
  late Map<String, dynamic> lesson = widget.lesson;
  final msgs = <_Msg>[];
  final answers = <int, String>{};
  final ctrl = TextEditingController();
  int qIndex = 0;
  bool busy = false;
  bool graded = false;
  bool saved = false;

  List get ideas => (lesson['ideas'] as List?) ?? const [];
  List get questions => (lesson['questions'] as List?) ?? const [];

  @override
  void initState() {
    super.initState();
    msgs.add(_Msg.assistant('${lesson['explanation'] ?? ''}', title: T('lesson_assistant')));
    if (ideas.isNotEmpty) {
      msgs.add(_Msg.assistant(
        [for (var i = 0; i < ideas.length; i++) '${qty(i + 1)}. ${ideas[i]}'].join('\n'),
        title: T('lesson_tab_ideas'),
      ));
    }
    _askNext();
  }

  @override
  void dispose() { ctrl.dispose(); super.dispose(); }

  void _askNext() {
    if (qIndex >= questions.length) return;
    final q = questions[qIndex];
    final opts = (q['options'] as List?)?.map((e) => '$e').toList();
    msgs.add(_Msg.assistant(
      '${q['q'] ?? ''}',
      title: '${T('lesson_q')} ${qty(qIndex + 1)} / ${qty(questions.length)}',
      options: (opts == null || opts.isEmpty) ? null : opts,
    ));
  }

  /// إجابة سؤال: بتتضاف كرسالة، وبعدها رد المساعد، وبعدها السؤال اللي بعده.
  Future<void> _answer(String value) async {
    if (busy || graded) return;
    final q = questions[qIndex];
    final id = (q['id'] as num?)?.toInt() ?? 0;
    final correct = '${q['answer'] ?? ''}'.trim();
    answers[id] = value;
    setState(() {
      msgs.add(_Msg.user(value));
      final isOpen = (q['options'] as List?)?.isEmpty ?? true;
      if (isOpen) {
        msgs.add(_Msg.assistant(T('lesson_open_saved')));
      } else {
        final ok = _same(value, correct);
        msgs.add(_Msg.assistant(
          ok ? '${T('lesson_correct')} ✔' : '${T('lesson_wrong')} — ${T('lesson_answer_is')} $correct',
        ));
      }
      qIndex++;
      ctrl.clear();
    });
    if (qIndex >= questions.length) {
      await _finish();
    } else {
      setState(_askNext);
    }
  }

  bool _same(String a, String b) {
    String n(String s) => s
        .replaceAll(RegExp(r'[\u064B-\u0652\u0640]'), '')
        .replaceAll(RegExp(r'[إأآا]'), 'ا')
        .replaceAll('ى', 'ي')
        .replaceAll('ة', 'ه')
        .replaceAll(RegExp(r'[^\p{L}\p{N} ]', unicode: true), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim()
        .toLowerCase();
    final x = n(a), y = n(b);
    return x == y || (x.isNotEmpty && y.isNotEmpty && (x.contains(y) || y.contains(x)));
  }

  Future<void> _finish() async {
    final s = context.read<AppState>();
    setState(() => busy = true);
    try {
      final list = questions.map((q) => {
        'id': (q['id'] as num?)?.toInt() ?? 0,
        'answer': answers[(q['id'] as num?)?.toInt() ?? 0] ?? '',
      }).toList();
      final r = await s.api.lessonGrade((lesson['id'] as num).toInt(), List<Map<String, dynamic>>.from(list));
      if (!mounted) return;
      setState(() {
        graded = true;
        final weak = (r['weak'] as List?) ?? const [];
        final next = (r['next'] as List?) ?? const [];
        msgs.add(_Msg.assistant(
          [
            '${T('lesson_score')}: ${qty((r['score'] as num?)?.toInt() ?? 0)} / ${qty((r['total'] as num?)?.toInt() ?? 0)}',
            if (weak.isNotEmpty) '\n${T('lesson_weak_title')}\n${weak.map((e) => '• $e').join('\n')}',
            if (next.isNotEmpty) '\n${T('lesson_next_title')}\n${next.map((e) => '• $e').join('\n')}',
          ].join('\n'),
          title: T('lesson_result'),
        ));
      });
    } catch (e) {
      if (mounted) toast(context, s.err(e), kind: ToastKind.error);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _save() async {
    final s = context.read<AppState>();
    try {
      await s.api.lessonSave((lesson['id'] as num).toInt());
      if (mounted) {
        setState(() => saved = true);
        toast(context, T('lesson_saved'), kind: ToastKind.done);
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final q = (graded || qIndex >= questions.length) ? null : questions[qIndex];
    final opts = (q?['options'] as List?)?.map((e) => '$e').toList() ?? const <String>[];
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Row(children: [
          Container(
            width: 32, height: 32,
            decoration: BoxDecoration(color: accentOn(context).withValues(alpha: .16), borderRadius: BorderRadius.circular(10)),
            child: Icon(Icons.auto_awesome_rounded, size: 17, color: accentOn(context)),
          ),
          const SizedBox(width: 8),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(T('lesson_assistant'), style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800)),
            Text('${lesson['title'] ?? ''}', maxLines: 1, overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 10.5, color: t.hintColor)),
          ])),
        ]),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        itemCount: msgs.length + (busy ? 1 : 0),
        itemBuilder: (_, i) {
          if (i >= msgs.length) return const _Typing();
          return _bubble(t, msgs[i]);
        },
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            if (opts.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Wrap(spacing: 6, runSpacing: 6, children: [
                  for (final o in opts)
                    InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: busy ? null : () => _answer(o),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: Theme.of(context).cardTheme.color,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: accentOn(context).withValues(alpha: .35)),
                        ),
                        child: Text(o, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                      ),
                    ),
                ]),
              ),
            Row(children: [
              if (graded)
                Expanded(
                  child: SizedBox(height: 48, child: FilledButton(
                    onPressed: saved ? null : _save,
                    child: Text(saved ? T('lesson_saved') : T('lesson_save'), style: const TextStyle(fontWeight: FontWeight.w800)),
                  )),
                )
              else if (q != null && opts.isEmpty)
                Expanded(
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 48),
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardTheme.color,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: TextField(
                      controller: ctrl,
                      minLines: 1, maxLines: 4,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (v) { if (v.trim().isNotEmpty) _answer(v.trim()); },
                      decoration: InputDecoration(
                        hintText: T('lesson_open_hint'),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                )
              else
                Expanded(
                  child: Center(
                    child: Text(T('lesson_pick_answer'), style: TextStyle(fontSize: 12, color: t.hintColor)),
                  ),
                ),
            ]),
          ]),
        ),
      ),
    );
  }

  Widget _bubble(ThemeData t, _Msg m) {
    final mine = m.mine;
    return Align(
      alignment: AlignmentDirectional.centerEnd,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 300),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.fromLTRB(12, 9, 12, 10),
        decoration: BoxDecoration(
          color: mine ? accentOn(context).withValues(alpha: .18) : const Color(0xFF1F2330),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(mine ? 16 : 5),
            bottomRight: Radius.circular(mine ? 5 : 16),
          ),
          border: mine ? Border.all(color: accentOn(context).withValues(alpha: .35)) : null,
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (m.title != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(m.title!, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: accentOn(context))),
            ),
          Text(m.text, style: const TextStyle(fontSize: 12.5, height: 1.85)),
        ]),
      ),
    );
  }
}

class _Typing extends StatelessWidget {
  const _Typing();
  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: const BoxDecoration(color: Color(0xFF1F2330), borderRadius: BorderRadius.all(Radius.circular(16))),
      child: const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.2)),
    ),
  );
}
