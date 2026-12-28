import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api.dart';
import '../strings.dart';
import '../widgets.dart';

/// ألوان الشات: ذهبي/كريمي على داكن، وبتتأقلم في الوضع الفاتح.
const _gold = Color(0xFFE0A63C);
const _goldSoft = Color(0xFFE2A53F);
const _goldDeep = Color(0xFFB8862A);
const _ink = Color(0xFF131722);
const _cream = Color(0xFFF5EFE2);
const _theirsDark = Color(0xFF1F2330);
const _capsuleDark = Color(0xFF1A1E29);

/// فلو الدرس على شكل شات مع مساعد دايرا: شرح، أفكار، سؤال في المرة كارت
/// تفاعلي جوه الشات، رد صح/غلط، وفي الآخر رسالة نتيجة + حفظ في مكتبتي.
class LessonChatScreen extends StatefulWidget {
  const LessonChatScreen({super.key, required this.lesson});
  final Map<String, dynamic> lesson;
  @override
  State<LessonChatScreen> createState() => _LessonChatScreenState();
}

class _Msg {
  _Msg.assistant(this.text, {this.title, this.options, this.correctIdx})
    : mine = false;
  _Msg.user(this.text)
    : title = null,
      options = null,
      correctIdx = null,
      mine = true;
  final String text;
  final String? title;
  final List<String>? options;
  final int? correctIdx;
  final bool mine;

  /// حالة كارت السؤال: الاختيار اللي اتداس، وهل اتقفل بعد الإجابة.
  int? picked;
  bool locked = false;
}

/// خطوة في الشات: يا رسالة من المساعد، يا سؤال مستني إجابة.
class _Step {
  _Step.msg(this.text, {this.title}) : q = null;
  _Step.q(this.q) : text = null, title = null;
  final String? text;
  final String? title;
  final Map<String, dynamic>? q;
}

class _LessonChatScreenState extends State<LessonChatScreen> {
  late Map<String, dynamic> lesson = widget.lesson;
  final msgs = <_Msg>[];
  final answers = <int, String>{};
  final ctrl = TextEditingController();
  final scroll = ScrollController();
  final inputFocus = FocusNode();
  final steps = <_Step>[];
  Map<String, dynamic>? activeQData;
  int asked = 0;
  int totalQ = 0;
  int qIndex = 0;
  bool busy = false;
  bool graded = false;
  bool saved = false;
  _Msg? activeQ;

  List get ideas => (lesson['ideas'] as List?) ?? const [];
  List get questions => (lesson['questions'] as List?) ?? const [];

  @override
  void initState() {
    super.initState();
    final sections = (lesson['sections'] as List?) ?? const [];
    if (sections.isEmpty) {
      steps.add(_Step.msg('${lesson['explanation'] ?? ''}', title: T('lesson_tab_explain')));
      if (ideas.isNotEmpty) {
        steps.add(_Step.msg(
          [for (var i = 0; i < ideas.length; i++) '${qty(i + 1)}. ${ideas[i]}'].join('\n'),
          title: T('lesson_tab_ideas'),
        ));
      }
    } else {
      // الشرح التفصيلي: كل قسم رسالة، وأسئلته بعدها على طول.
      for (final raw in sections) {
        final sec = Map<String, dynamic>.from(raw as Map);
        steps.add(_Step.msg(_sectionText(sec)));
        for (final q in ((sec['questions'] as List?) ?? const [])) {
          steps.add(_Step.q(Map<String, dynamic>.from(q as Map)));
        }
      }
      if (questions.isNotEmpty) {
        steps.add(_Step.msg(T('lesson_final_qs'), title: T('lesson_tab_questions')));
      }
    }
    for (final q in questions) {
      steps.add(_Step.q(Map<String, dynamic>.from(q as Map)));
    }
    totalQ = steps.where((s) => s.q != null).length;
    _pump();
  }

  /// نص القسم: العنوان، الشرح، مثال، اللي لازم يحفظه، والأخطاء الشائعة.
  String _sectionText(Map<String, dynamic> sec) {
    final b = StringBuffer();
    final head = '${sec['heading'] ?? ''}'.trim();
    final body = '${sec['body'] ?? ''}'.trim();
    if (head.isNotEmpty) b.writeln(head);
    if (body.isNotEmpty) b.write(body);
    final ex = '${sec['example'] ?? ''}'.trim();
    if (ex.isNotEmpty) b.write('\n\nمثال: $ex');
    final keep = ((sec['must_keep'] as List?) ?? const []).map((e) => '$e').where((e) => e.trim().isNotEmpty);
    if (keep.isNotEmpty) b.write('\n\n${T('lesson_must_keep')}\n${keep.map((e) => '• $e').join('\n')}');
    final mis = ((sec['mistakes'] as List?) ?? const []).map((e) => '$e').where((e) => e.trim().isNotEmpty);
    if (mis.isNotEmpty) b.write('\n\n${T('lesson_mistakes')}\n${mis.map((e) => '• $e').join('\n')}');
    return b.toString().trim();
  }

  /// بيطلّع الرسائل الجاية لحد ما يوصل لسؤال، فوقف يستنى الإجابة.
  void _pump() {
    while (steps.isNotEmpty) {
      final st = steps.removeAt(0);
      if (st.q == null) {
        msgs.add(_Msg.assistant(st.text ?? '', title: st.title));
        continue;
      }
      final q = st.q!;
      final opts = (q['options'] as List?)?.map((e) => '$e').toList();
      final correct = '${q['answer'] ?? ''}'.trim();
      int? ci;
      if (opts != null && opts.isNotEmpty) {
        for (var i = 0; i < opts.length; i++) {
          if (_same(opts[i], correct)) {
            ci = i;
            break;
          }
        }
      }
      final m = _Msg.assistant(
        '${q['q'] ?? ''}',
        title: '${T('lesson_q')} ${qty(asked + 1)} / ${qty(totalQ)}',
        options: (opts == null || opts.isEmpty) ? null : opts,
        correctIdx: ci,
      );
      msgs.add(m);
      activeQ = m;
      activeQData = q;
      asked++;
      return;
    }
    activeQ = null;
    activeQData = null;
  }

  @override
  void dispose() {
    ctrl.dispose();
    scroll.dispose();
    inputFocus.dispose();
    super.dispose();
  }

  /// إجابة سؤال: بتتضاف كرسالة، وبعدها رد المساعد، وبعدها السؤال اللي بعده.
  Future<void> _answer(String value, {int? picked}) async {
    if (busy || graded) return;
    final q = activeQData;
    if (q == null) return;
    final id = (q['id'] as num?)?.toInt() ?? 0;
    final correct = '${q['answer'] ?? ''}'.trim();
    // بنصحح آخر أسئلة الدرس بس (اللي جاية من السيرفر)، وأسئلة الأجزاء تدريب.
    if (steps.where((s) => s.q != null).isEmpty) answers[id] = value;
    setState(() {
      activeQ?.locked = true;
      activeQ?.picked = picked;
      msgs.add(_Msg.user(value));
      final isOpen = (q['options'] as List?)?.isEmpty ?? true;
      if (isOpen) {
        msgs.add(_Msg.assistant(T('lesson_open_saved')));
      } else {
        final ok = _same(value, correct);
        msgs.add(
          _Msg.assistant(
            ok
                ? '${T('lesson_correct')} ✔'
                : '${T('lesson_wrong')} — ${T('lesson_answer_is')} $correct',
          ),
        );
      }
      qIndex++;
      ctrl.clear();
    });
    _toEnd();
    final more = steps.where((s) => s.q != null).isNotEmpty;
    if (!more) {
      setState(_pump);
      await _finish();
    } else {
      setState(_pump);
      _toEnd();
    }
  }

  void _toEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!scroll.hasClients) return;
      scroll.animateTo(
        scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOut,
      );
    });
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
    return x == y ||
        (x.isNotEmpty && y.isNotEmpty && (x.contains(y) || y.contains(x)));
  }

  Future<void> _finish() async {
    final s = context.read<AppState>();
    setState(() => busy = true);
    try {
      final list = questions
          .map(
            (q) => {
              'id': (q['id'] as num?)?.toInt() ?? 0,
              'answer': answers[(q['id'] as num?)?.toInt() ?? 0] ?? '',
            },
          )
          .toList();
      final r = await s.api.lessonGrade(
        (lesson['id'] as num).toInt(),
        List<Map<String, dynamic>>.from(list),
      );
      if (!mounted) return;
      setState(() {
        graded = true;
        final weak = (r['weak'] as List?) ?? const [];
        final next = (r['next'] as List?) ?? const [];
        msgs.add(
          _Msg.assistant(
            [
              '${T('lesson_score')}: ${qty((r['score'] as num?)?.toInt() ?? 0)} / ${qty((r['total'] as num?)?.toInt() ?? 0)}',
              if (weak.isNotEmpty)
                '\n${T('lesson_weak_title')}\n${weak.map((e) => '• $e').join('\n')}',
              if (next.isNotEmpty)
                '\n${T('lesson_next_title')}\n${next.map((e) => '• $e').join('\n')}',
            ].join('\n'),
            title: T('lesson_result'),
          ),
        );
      });
      _toEnd();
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
    final dark = t.brightness == Brightness.dark;
    final q = (graded || qIndex >= questions.length) ? null : questions[qIndex];
    final opts =
        (q?['options'] as List?)?.map((e) => '$e').toList() ??
        const <String>[];
    final open = q != null && opts.isEmpty;
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        // زي شات المساعد: هيدر معتم عشان الرسايل متعديش وراه.
        backgroundColor: t.colorScheme.surface,
        titleSpacing: 0,
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: _gold.withValues(alpha: .16),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.auto_awesome_rounded,
                size: 18,
                color: _goldSoft,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    T('lesson_assistant'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${T('lesson_assistant_sub')} ${lesson['title'] ?? ''}'
                        .trim(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11.5, color: t.hintColor),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: ListView.builder(
        controller: scroll,
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
        itemCount: msgs.length + (busy ? 1 : 0),
        itemBuilder: (_, i) {
          if (i >= msgs.length) return _Typing(dark: dark);
          return _bubble(t, dark, msgs[i]);
        },
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 6, 10, 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (graded)
                SizedBox(
                  height: 48,
                  child: FilledButton(
                    onPressed: saved ? null : _save,
                    child: Text(
                      saved ? T('lesson_saved') : T('lesson_save'),
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                )
              else
                _composer(t, dark, open: open),
            ],
          ),
        ),
      ),
    );
  }

  /// الكومبوزر: كبسولة، والنص على طول جواها من غير مربع ولا إطار داخلي،
  /// وزرار إرسال أبيض/كريمي (مفيش ذهبي هنا).
  Widget _composer(ThemeData t, bool dark, {required bool open}) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
      decoration: BoxDecoration(
        color: dark ? _capsuleDark : Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: dark ? null : Border.all(color: const Color(0xFFE3DED1)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          SizedBox(
            width: 36,
            height: 36,
            child: Material(
              color: dark ? _cream : const Color(0xFFF3ECDD),
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: open
                    ? () {
                        final v = ctrl.text.trim();
                        if (v.isNotEmpty) _answer(v);
                      }
                    : null,
                child: const Icon(
                  Icons.arrow_upward_rounded,
                  size: 19,
                  color: _ink,
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: open
                ? GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onTap: () => inputFocus.requestFocus(),
                    child: TextField(
                      controller: ctrl,
                      focusNode: inputFocus,
                      minLines: 1,
                      maxLines: 4,
                      keyboardType: TextInputType.multiline,
                      textInputAction: TextInputAction.newline,
                      cursorColor: dark ? _cream : _ink,
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.5,
                        color: dark ? _cream : const Color(0xFF1A1D26),
                      ),
                      decoration: InputDecoration(
                        hintText: T('lesson_open_hint'),
                        hintStyle: TextStyle(fontSize: 12.5, color: t.hintColor),
                        filled: false,
                        fillColor: Colors.transparent,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 2,
                          vertical: 9,
                        ),
                      ),
                    ),
                  )
                : Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 9,
                    ),
                    child: Text(
                      T('lesson_pick_in_card'),
                      style: TextStyle(fontSize: 12.5, color: t.hintColor),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _bubble(ThemeData t, bool dark, _Msg m) {
    final mine = m.mine;
    final bg = mine ? _gold : (dark ? _theirsDark : Colors.white);
    final fg = mine ? _ink : (dark ? _cream : const Color(0xFF1A1D26));
    final label = mine
        ? _ink.withValues(alpha: .70)
        : (dark ? _goldSoft : _goldDeep);
    return Align(
      alignment: mine
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 300),
        margin: const EdgeInsets.only(bottom: 8),
        padding: EdgeInsets.fromLTRB(
          12,
          9,
          12,
          m.options != null ? 11 : 8,
        ),
        decoration: BoxDecoration(
          color: bg,
          border: (!mine && !dark)
              ? Border.all(color: const Color(0xFFE6E1D4))
              : null,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(mine ? 18 : 6),
            bottomRight: Radius.circular(mine ? 6 : 18),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (m.title != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  m.title!,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: label,
                  ),
                ),
              ),
            Text(
              m.text,
              style: TextStyle(fontSize: 13.5, height: 1.75, color: fg),
            ),
            if (m.options != null) ...[
              const SizedBox(height: 8),
              for (var i = 0; i < m.options!.length; i++)
                _optionRow(dark, m, i, fg),
            ],
          ],
        ),
      ),
    );
  }

  /// سطر اختيار جوه كارت السؤال: بيتلوّن ذهبي لو صح، ورصاصي لو غلط بعد الإجابة.
  Widget _optionRow(bool dark, _Msg m, int i, Color fg) {
    final answered = m.locked;
    final isCorrect = m.correctIdx == i;
    final isPicked = m.picked == i;
    final showRight = answered && isCorrect;
    final showWrong = answered && isPicked && !isCorrect;
    final base = dark ? Colors.white.withValues(alpha: .055) : const Color(0xFFF4F1E8);
    final bg = showRight
        ? _gold.withValues(alpha: dark ? .20 : .18)
        : base;
    final border = showRight
        ? _gold.withValues(alpha: .75)
        : (dark
              ? Colors.white.withValues(alpha: .08)
              : const Color(0xFFE2DCCB));
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Opacity(
        opacity: answered && !showRight && !showWrong ? .45 : 1,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: answered || busy
              ? null
              : () => _answer(m.options![i], picked: i),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    m.options![i],
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: showRight ? (dark ? _cream : _ink) : fg,
                    ),
                  ),
                ),
                if (showRight)
                  const Icon(Icons.check_rounded, size: 16, color: _goldSoft)
                else if (showWrong)
                  Icon(
                    Icons.close_rounded,
                    size: 16,
                    color: fg.withValues(alpha: .55),
                  )
                else
                  Icon(
                    Icons.circle_outlined,
                    size: 14,
                    color: fg.withValues(alpha: .28),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Typing extends StatelessWidget {
  const _Typing({required this.dark});
  final bool dark;
  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: dark ? _theirsDark : Colors.white,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(18),
          topRight: Radius.circular(18),
          bottomLeft: Radius.circular(6),
          bottomRight: Radius.circular(18),
        ),
      ),
      child: const SizedBox(
        width: 18,
        height: 18,
        child: CircularProgressIndicator(strokeWidth: 2.2),
      ),
    ),
  );
}
