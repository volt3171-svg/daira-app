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
import 'lesson_chat.dart';

/// اسم الملف الخام (underscores وشرطات وامتداد) بيتحوّل لعنوان مقروء.
String prettyLessonName(String raw) {
  var n = raw.replaceAll(RegExp(r'\.(pdf|jpe?g|png|webp)$', caseSensitive: false), '');
  n = n.replaceAll(RegExp(r'[_\-\u2013\u2014]+'), ' ');
  n = n.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (n.length > 60) n = '${n.substring(0, 60).trim()}…';
  return n.isEmpty ? raw : n;
}

/// درس جديد: المستخدم يرفع PDF أو صورة الدرس، والمساعد يشرحه ويختبره.
class LessonScreen extends StatefulWidget {
  const LessonScreen({super.key});
  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

/// إطار متقطّع (dashed) زي كارت الرفع في الرندر.
class _DashedBorder extends CustomPainter {
  _DashedBorder({required this.color, this.radius = 22, this.dash = 7, this.gap = 5, this.stroke = 1.4});
  final Color color;
  final double radius;
  final double dash;
  final double gap;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(
        Offset.zero & size,
        Radius.circular(radius),
      ));
    for (final m in path.computeMetrics()) {
      var d = 0.0;
      while (d < m.length) {
        final next = d + dash > m.length ? m.length : d + dash;
        canvas.drawPath(m.extractPath(d, next), paint);
        d = next + gap;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorder old) =>
      old.color != color || old.radius != radius || old.dash != dash;
}

class _LessonScreenState extends State<LessonScreen> {
  final title = TextEditingController();
  String? path;          // مسار الملف بعد الرفع
  String? kind;          // pdf | image
  String? fileName;
  bool busy = false;
  double progress = 0;
  String? error;
  int pageFrom = 1;
  final search = TextEditingController();

  @override
  void dispose() {
    title.dispose();
    search.dispose();
    super.dispose();
  }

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
        fileName = prettyLessonName(name);
        if (title.text.trim().isEmpty) title.text = prettyLessonName(name);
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
      final lesson = await s.api.lessonExplain(
        path: p,
        kind: kind ?? 'pdf',
        title: title.text.trim(),
        pageFrom: pageFrom,
      );
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => LessonChatScreen(lesson: lesson)),
      );
    } catch (e) {
      if (mounted) setState(() => error = s.err(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  static const _gold = Color(0xFFE0A63C);
  static const _cream = Color(0xFFF5EFE2);
  static const _ink = Color(0xFF131722);

  String _arDate(DateTime d) {
    const months = [
      'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
      'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
    ];
    final local = d.toLocal();
    return '${qty(local.day)} ${months[local.month - 1]}';
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final dark = t.brightness == Brightness.dark;
    final cardBg = dark ? const Color(0xFF1A1E29) : Colors.white;
    final sub = TextStyle(fontSize: 11.5, height: 1.55, color: t.hintColor);
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(T('lesson_new')),
        actions: [
          IconButton(
            tooltip: T('lesson_library'),
            onPressed: () => _library(context),
            icon: const Icon(Icons.menu_book_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          // كارت الرفع
          InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: busy ? null : () => _showPick(context),
            child: CustomPaint(
              foregroundPainter: path == null
                  ? _DashedBorder(color: _gold.withValues(alpha: .75))
                  : null,
              child: Container(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(22),
                border: path == null
                    ? null
                    : Border.all(color: _gold.withValues(alpha: .35), width: 1.4),
              ),
              child: Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: const BoxDecoration(
                      color: _gold,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      path == null
                          ? Icons.arrow_upward_rounded
                          : Icons.check_rounded,
                      color: _ink,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          path == null
                              ? T('lesson_upload')
                              : (fileName ?? T('lesson_ready')),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          path == null
                              ? T('lesson_upload_sub')
                              : T('lesson_ready_hint'),
                          style: sub,
                        ),
                      ],
                    ),
                  ),
                ],
                ),
              ),
            ),
          ),
          if (busy && progress > 0 && progress < 1) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(value: progress, minHeight: 4),
            ),
          ],
          const SizedBox(height: 16),
          Text(
            T('lesson_name'),
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: t.hintColor,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(18),
            ),
            child: TextField(
              controller: title,
              decoration: InputDecoration(
                hintText: T('lesson_name_hint'),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 14,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          // اختيار رقم الصفحة للملف الممسوح
          Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: _gold.withValues(alpha: .16),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.description_rounded,
                    size: 19,
                    color: _gold,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        T('lesson_page_row'),
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(T('lesson_page_hint'), style: sub),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _stepBtn(Icons.remove_rounded, dark, () {
                  if (pageFrom > 1) setState(() => pageFrom--);
                }),
                SizedBox(
                  width: 46,
                  child: Center(
                    child: Text(
                      qty(pageFrom),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                _stepBtn(Icons.add_rounded, dark, () {
                  setState(() => pageFrom++);
                }),
              ],
            ),
          ),
          if (error != null) ...[
            const SizedBox(height: 10),
            Text(
              error!,
              style: const TextStyle(color: kPink, fontSize: 12.5),
            ),
          ],
          const SizedBox(height: 16),
          SizedBox(
            height: 52,
            child: FilledButton(
              onPressed: (busy || path == null) ? null : _explain,
              style: FilledButton.styleFrom(
                backgroundColor: _cream,
                foregroundColor: _ink,
                disabledBackgroundColor: _cream.withValues(alpha: .55),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
              child: busy && progress == 0
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: _ink,
                      ),
                    )
                  : Text(
                      T('lesson_go'),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14.5,
                        color: _ink,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            T('lesson_quota_note'),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 10.5, color: t.hintColor),
          ),
        ],
      ),
    );
  }

  Widget _stepBtn(IconData icon, bool dark, VoidCallback onTap) => SizedBox(
    width: 32,
    height: 32,
    child: Material(
      color: dark ? Colors.white.withValues(alpha: .07) : const Color(0xFFF1EADC),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Icon(icon, size: 17, color: _gold),
      ),
    ),
  );

  /// مكتبتي: بحث فوق + صفوف الدروس، والضغط بيفتح نفس الشرح والأسئلة.
  Future<void> _library(BuildContext context) async {
    final s = context.read<AppState>();
    List<Map<String, dynamic>> items = const [];
    try {
      items = await s.api.myLessons();
    } catch (_) {}
    if (!context.mounted) return;
    await showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (c) {
        final t = Theme.of(c);
        final dark = t.brightness == Brightness.dark;
        return StatefulBuilder(
          builder: (c, setSheet) {
            final query = search.text.trim();
            final shown = query.isEmpty
                ? items
                : items
                      .where(
                        (e) => '${e['title'] ?? ''}'.contains(query),
                      )
                      .toList();
            return Container(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 18),
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(c).size.height * .78,
              ),
              decoration: glassCardDecoration(c, 26),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: t.dividerColor,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(
                        Icons.menu_book_rounded,
                        size: 18,
                        color: _gold,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        T('lesson_library'),
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    decoration: BoxDecoration(
                      color: dark
                          ? Colors.white.withValues(alpha: .05)
                          : Colors.black.withValues(alpha: .035),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: TextField(
                      controller: search,
                      onChanged: (_) => setSheet(() {}),
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        hintText: T('lesson_search_hint'),
                        hintStyle: TextStyle(fontSize: 12.5, color: t.hintColor),
                        prefixIcon: Icon(
                          Icons.search_rounded,
                          size: 19,
                          color: t.hintColor,
                        ),
                        filled: false,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(vertical: 13),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Flexible(
                    child: shown.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.symmetric(vertical: 26),
                            child: Text(
                              items.isEmpty
                                  ? T('lesson_library_empty')
                                  : T('lesson_no_search'),
                              style: TextStyle(color: t.hintColor),
                            ),
                          )
                        : ListView.separated(
                            shrinkWrap: true,
                            padding: EdgeInsets.zero,
                            itemCount: shown.length,
                            separatorBuilder: (_, __) => Divider(
                              height: 1,
                              color: t.dividerColor.withValues(alpha: .5),
                            ),
                            itemBuilder: (_, i) {
                              final it = shown[i];
                              final qs = (it['questions'] as List?)?.length ?? 0;
                              final pg = (it['pages'] as num?)?.toInt() ?? 0;
                              final made = DateTime.tryParse(
                                '${it['created_at'] ?? ''}',
                              );
                              final line = [
                                '${it['source_kind'] == 'pdf' ? 'PDF' : T('lesson_image')}',
                                if (pg > 0) '${qty(pg)} ${T('lesson_page_unit')}',
                                if (qs > 0) '${qty(qs)} ${T('lesson_questions_count')}',
                              ].join(' · ');
                              return InkWell(
                                borderRadius: BorderRadius.circular(14),
                                onTap: () {
                                  Navigator.pop(c);
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => LessonChatScreen(lesson: it),
                                    ),
                                  );
                                },
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                    horizontal: 2,
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              '${it['title'] ?? ''}',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              line,
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: t.hintColor,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (made != null)
                                        Text(
                                          _arDate(made),
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            color: t.hintColor,
                                          ),
                                        ),
                                      const SizedBox(width: 10),
                                      Container(
                                        width: 38,
                                        height: 38,
                                        decoration: BoxDecoration(
                                          color: _gold.withValues(alpha: .16),
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.school_rounded,
                                          size: 19,
                                          color: _gold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          },
        );
      },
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
