import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// ذاكرة المساعد: حاجات المستخدم قالها عن نفسه في محادثاته، بتتخزن على الجهاز
/// نفسه (SharedPreferences) وبتتبعت مع كل سؤال كسياق، عشان المساعد يعرفه من
/// غير ما يبدأ من الصفر كل مرة. مفيش أي خدمة مدفوعة ومفيش رفع لسيرفر تاني.
class AiMemory {
  static const _maxFacts = 60;
  static const _maxBlockChars = 1400;

  /// كل حقيقة: نوعها والقيمة، عشان التكرار يتشال.
  final Map<String, String> facts;

  AiMemory([Map<String, String>? initial]) : facts = initial ?? <String, String>{};

  static String _key(String uid) => 'ai_mem_$uid';

  static Future<AiMemory> load(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key(uid));
    if (raw == null || raw.isEmpty) return AiMemory();
    try {
      final m = jsonDecode(raw);
      if (m is Map) {
        return AiMemory(m.map((k, v) => MapEntry('$k', '$v')));
      }
    } catch (_) {}
    return AiMemory();
  }

  Future<void> save(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key(uid), jsonEncode(facts));
  }

  /// بيقرا رسالة المستخدم ويطلّع منها أي حقيقة تفضل صح بعد أسبوع.
  /// بيرجع true لو في حاجة جديدة اتخزنت.
  bool learn(String text) {
    final t = text.trim();
    if (t.isEmpty) return false;
    final norm = t
        .replaceAll(RegExp(r'[\u064B-\u0652\u0640]'), '')
        .replaceAll(RegExp('[إأآٱ]'), 'ا')
        .replaceAll('ى', 'ي')
        .replaceAll('ة', 'ه');
    var added = false;
    void put(String k, String v) {
      if (v.trim().isEmpty) return;
      if (facts[k] == v) return;
      facts[k] = v;
      added = true;
    }

    // النظام الدراسي والصف
    final sys = RegExp(r'(بكالوريا|ثانويه عامه)').firstMatch(norm);
    final grade = RegExp(r'(اول|تاني|تالت|اولى|تانيه|تالته)\s*(ثانوي|بكالوريا|اعدادي|اعداديه)?').firstMatch(norm);
    if (sys != null) put('system', sys.group(1) == 'بكالوريا' ? 'بكالوريا' : 'ثانوية عامة');
    if (grade != null && (norm.contains('ثانوي') || norm.contains('بكالوريا') || norm.contains('صف'))) {
      final g = grade.group(1)!;
      put('grade', (g == 'اول' || g == 'اولى') ? 'الأول' : (g == 'تاني' || g == 'تانيه') ? 'التاني' : 'التالت');
    }
    // المسار
    final track = RegExp(r'مسار\s+([\p{L} ]{3,40})', unicode: true).firstMatch(norm);
    if (track != null) put('track', track.group(1)!.trim());

    // مواد بيذاكرها
    for (final m in RegExp(r'(?:بذاكر|بدرس|عندي|مادتي|ماده)\s+([\p{L} ]{3,30})', unicode: true).allMatches(norm)) {
      final sub = m.group(1)!.trim();
      if (sub.length >= 3) put('subject:$sub', sub);
    }
    // أهدافه
    for (final m in RegExp(r'(?:عايز|ناوي|هدفى|هدفي|بحاول)\s+([^.!؟\n]{4,80})').allMatches(norm)) {
      put('goal', m.group(1)!.trim());
    }
    // تفضيلاته
    for (final m in RegExp(r'(?:بحب|مبحبش|مش بحب|بكره)\s+([^.!؟\n]{3,60})').allMatches(norm)) {
      put('like:${m.group(1)!.trim()}', m.group(0)!.trim());
    }
    // مدرسته أو مدينته لو قالها
    final school = RegExp(r'(?:مدرستي|مدرستى|انا في مدرسه|ثانويه)\s+([\p{L} ]{3,40})', unicode: true).firstMatch(norm);
    if (school != null) put('school', school.group(1)!.trim());

    if (facts.length > _maxFacts) {
      final keep = facts.entries.toList().reversed.take(_maxFacts).toList().reversed;
      facts
        ..clear()
        ..addEntries(keep);
    }
    return added;
  }

  bool get isEmpty => facts.isEmpty;

  /// النص اللي بيتحط في سياق المساعد. فاضي لو مفيش حاجة متخزنة.
  String block() {
    if (facts.isEmpty) return '';
    final lines = <String>[];
    final sys = facts['system'];
    final grade = facts['grade'];
    final track = facts['track'];
    if (sys != null || grade != null || track != null) {
      lines.add('مستواه الدراسي: ${[sys, grade == null ? null : 'الصف $grade', track == null ? null : 'مسار $track'].whereType<String>().join(' ')}'.trim());
    }
    final school = facts['school'];
    if (school != null) lines.add('مدرسته: $school');
    final subs = facts.entries.where((e) => e.key.startsWith('subject:')).map((e) => e.value).toSet();
    if (subs.isNotEmpty) lines.add('مواد بيذاكرها: ${subs.join('، ')}');
    final goals = facts.entries.where((e) => e.key == 'goal').map((e) => e.value).toSet();
    if (goals.isNotEmpty) lines.add('أهدافه: ${goals.join('، ')}');
    final likes = facts.entries.where((e) => e.key.startsWith('like:')).map((e) => e.value).toSet();
    if (likes.isNotEmpty) lines.add('تفضيلاته: ${likes.join('، ')}');
    if (lines.isEmpty) return '';
    var out = 'حاجات المستخدم قالها عن نفسه في محادثات سابقة (استخدمها كسياق، ومتقولهاش ليه كأنك بتقرا من ورقة):\n- ${lines.join('\n- ')}';
    if (out.length > _maxBlockChars) out = out.substring(0, _maxBlockChars);
    return out;
  }
}
