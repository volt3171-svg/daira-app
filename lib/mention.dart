import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'api.dart';
import 'glass_theme.dart';
import 'screens/open_profile.dart';
import 'screens/profile_home.dart' show kProfGold;
import 'widgets.dart';

/// منشن في نص: @username
final RegExp kMentionRe = RegExp(
  r'(?<![A-Za-z0-9_.%+@-])@([A-Za-z][A-Za-z0-9_]{2,19})(?![A-Za-z0-9_])',
);

/// المنشن اللي بيتكتب دلوقتي (آخر @ قبل المؤشر).
final RegExp kMentionTypingRe = RegExp(
  r'(?<![A-Za-z0-9_.%+@-])@([A-Za-z][A-Za-z0-9_]{0,19})$',
);

/// نص فيه منشن: الاسم بيتلوّن ويتنسّق، والضغط عليه يفتح بروفايل صاحبه.
class MentionText extends StatefulWidget {
  const MentionText(
    this.text, {
    super.key,
    this.style,
    this.maxLines,
    this.align = TextAlign.start,
  });

  final String text;
  final TextStyle? style;
  final int? maxLines;
  final TextAlign align;

  @override
  State<MentionText> createState() => _MentionTextState();
}

class _MentionTextState extends State<MentionText> {
  final List<TapGestureRecognizer> _recs = [];

  @override
  void dispose() {
    for (final r in _recs) {
      r.dispose();
    }
    super.dispose();
  }

  void _open(String username) async {
    final s = context.read<AppState>();
    try {
      final r = await s.api.searchPeople('@$username');
      final hit = r.firstWhere(
        (e) => '${e['username'] ?? ''}'.toLowerCase() == username.toLowerCase(),
        orElse: () => const <String, dynamic>{},
      );
      final id = hit['id'];
      if (id != null && mounted) openUserProfile(context, id);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    for (final r in _recs) {
      r.dispose();
    }
    _recs.clear();
    final base = widget.style ?? const TextStyle();
    final mentionStyle = base.copyWith(
      color: kProfGold,
      fontWeight: FontWeight.w800,
    );
    final spans = <InlineSpan>[];
    var last = 0;
    for (final m in kMentionRe.allMatches(widget.text)) {
      if (m.start > last) {
        spans.add(TextSpan(text: widget.text.substring(last, m.start)));
      }
      final user = m.group(1) ?? '';
      final rec = TapGestureRecognizer()..onTap = () => _open(user);
      _recs.add(rec);
      // LTR isolate so "@name" keeps the @ on the left inside RTL Arabic text.
      spans.add(TextSpan(
          text: '\u2066@$user\u2069', style: mentionStyle, recognizer: rec));
      last = m.end;
    }
    if (last < widget.text.length) {
      spans.add(TextSpan(text: widget.text.substring(last)));
    }
    return Text.rich(
      TextSpan(children: spans),
      style: base,
      maxLines: widget.maxLines,
      overflow: widget.maxLines == null ? null : TextOverflow.ellipsis,
      textAlign: widget.align,
    );
  }
}

/// قائمة اقتراحات المنشن: بتظهر لما يكتب @ وبيختار اسم.
class MentionController extends ChangeNotifier {
  MentionController(this.fetch);
  final Future<List<Map<String, dynamic>>> Function(String q) fetch;

  List<Map<String, dynamic>> suggestions = const [];
  String query = '';
  Timer? _deb;

  bool get active => suggestions.isNotEmpty;

  void update(String text, TextSelection sel) {
    final upto = sel.isValid
        ? text.substring(0, sel.baseOffset.clamp(0, text.length))
        : text;
    final m = kMentionTypingRe.firstMatch(upto);
    if (m == null) {
      _deb?.cancel();
      if (suggestions.isNotEmpty) {
        suggestions = const [];
        notifyListeners();
      }
      return;
    }
    final q = m.group(1) ?? '';
    _deb?.cancel();
    _deb = Timer(const Duration(milliseconds: 200), () async {
      try {
        final r = await fetch(q);
        suggestions = r.take(5).toList();
      } catch (_) {
        suggestions = const [];
      }
      query = q;
      notifyListeners();
    });
  }

  /// بيحط @username مكان اللي اتكتب ويسيب مسافة بعده.
  void insert(TextEditingController c, Map<String, dynamic> user) {
    final name = '${user['username'] ?? ''}'.trim();
    if (name.isEmpty) return;
    final text = c.text;
    final sel = c.selection;
    final upto = sel.isValid ? text.substring(0, sel.baseOffset) : text;
    final m = kMentionTypingRe.firstMatch(upto);
    if (m == null) return;
    final before = text.substring(0, m.start);
    final after = text.substring(m.end);
    final insert = '@$name ';
    c.value = TextEditingValue(
      text: before + insert + after,
      selection: TextSelection.collapsed(offset: (before + insert).length),
    );
    suggestions = const [];
    notifyListeners();
  }

  @override
  void dispose() {
    _deb?.cancel();
    super.dispose();
  }
}

/// ليستة الاقتراحات (بترندر فوق مربع الكتابة).
class MentionSuggestions extends StatelessWidget {
  const MentionSuggestions({
    super.key,
    required this.controller,
    required this.field,
  });

  final MentionController controller;
  final TextEditingController field;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return AnimatedBuilder(
      animation: controller,
      builder: (ctx, _) {
        if (!controller.active) return const SizedBox.shrink();
        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          constraints: const BoxConstraints(maxHeight: 210),
          decoration: BoxDecoration(
            color: t.cardTheme.color,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: t.dividerColor.withValues(alpha: .5)),
          ),
          child: ListView.separated(
            shrinkWrap: true,
            padding: const EdgeInsets.symmetric(vertical: 6),
            itemCount: controller.suggestions.length,
            separatorBuilder: (_, __) => const SizedBox(height: 2),
            itemBuilder: (_, i) {
              final u = controller.suggestions[i];
              final name = '${u['name'] ?? ''}'.trim();
              final user = '${u['username'] ?? ''}'.trim();
              return InkWell(
                onTap: () => controller.insert(field, u),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(
                    children: [
                      FramedAvatar(
                        photo: u['photo'],
                        name: name,
                        size: 28,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: nameWithBadge(
                          name.isEmpty ? user : name,
                          kind: '${u['verified_kind'] ?? ''}',
                          style: TextStyle(
                            fontFamily: kAppFont,
                            fontFamilyFallback: kAppFallback,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: t.colorScheme.onSurface,
                          ),
                        ),
                      ),
                      Text(
                        '@$user',
                        // اللاتيني في سطر عربي بيتقلب، فبنثبته LTR عشان يبان @sara.
                        textDirection: TextDirection.ltr,
                        style: TextStyle(
                          fontFamily: kAppFont,
                          fontFamilyFallback: kAppFallback,
                          fontSize: 11.5,
                          color: t.hintColor,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
