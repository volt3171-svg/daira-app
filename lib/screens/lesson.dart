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
      final lesson = await s.api.lessonExplain(path: p, kind: kind ?? 'pdf', title: title.text.trim());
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
                Navigator.push(context, MaterialPageRoute(builder: (_) => LessonChatScreen(lesson: it)));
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
