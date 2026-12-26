import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'strings.dart';
import 'widgets.dart';

/// صفحة القواعد وصفحة الخصوصية اللي الكارت بيفتحهم.
const kRulesUrl = 'https://dayra-link.surge.sh/rules.html';
const kPrivacyUrl = 'https://dayra-link.surge.sh/privacy.html';

/// المينت اللي في الشكل اللي اتوافق عليه (أفتح شوية من مينت الزرار).
const _cardMint = Color(0xFF94A3B8);

/// كارت الموافقة على قواعد دايرا في شاشة التسجيل.
///
/// الكارت كله بيتضغط عشان يختار، وفيه لينكين جواه: «قواعد دايرا» بيفتح صفحة
/// القواعد، و«سياسة الخصوصية» بيفتح صفحة الخصوصية. اللينكين بيفتحوا برّه
/// التطبيق من غير ما يقلبوا الاختيار.
class RulesConsentCard extends StatefulWidget {
  const RulesConsentCard({super.key, required this.value, required this.onChanged, this.openUrl});

  final bool value;
  final ValueChanged<bool> onChanged;

  /// في الاختبارات بس. في التطبيق بيعدي فاضي وبنفتح المتصفح.
  final Future<void> Function(String url)? openUrl;

  @override
  State<RulesConsentCard> createState() => _RulesConsentCardState();
}

class _RulesConsentCardState extends State<RulesConsentCard> {
  late final TapGestureRecognizer _rulesTap = TapGestureRecognizer()..onTap = () => _open(kRulesUrl);
  late final TapGestureRecognizer _privacyTap = TapGestureRecognizer()..onTap = () => _open(kPrivacyUrl);

  Future<void> _open(String url) async {
    final f = widget.openUrl;
    if (f != null) {
      await f(url);
      return;
    }
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  @override
  void dispose() {
    _rulesTap.dispose();
    _privacyTap.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final on = widget.value;
    final base = dark ? Colors.white : Colors.black;
    final accent = dark ? _cardMint : kSlate;
    final title = dark ? const Color(0xFFDCE4EE) : const Color(0xFF1B1E27);

    final titleStyle = TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: title, height: 1.4);
    final linkTitle = titleStyle.copyWith(
      color: accent,
      decoration: TextDecoration.underline,
      decorationColor: accent.withValues(alpha: 0.5),
      decorationThickness: 1,
    );
    final bodyStyle = TextStyle(fontSize: 11.5, color: theme.hintColor, height: 1.7);
    final linkBody = bodyStyle.copyWith(
      color: accent,
      decoration: TextDecoration.underline,
      decorationColor: accent.withValues(alpha: 0.3),
      decorationThickness: 1,
    );

    return Semantics(
      container: true,
      checked: on,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: on ? accent.withValues(alpha: 0.5) : base.withValues(alpha: 0.09)),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: on
                ? [accent.withValues(alpha: 0.12), accent.withValues(alpha: 0.04)]
                : [base.withValues(alpha: dark ? 0.05 : 0.04), base.withValues(alpha: dark ? 0.02 : 0.01)],
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => widget.onChanged(!on),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: on ? accent.withValues(alpha: 0.18) : Colors.transparent,
                        border: Border.all(color: on ? accent : base.withValues(alpha: 0.25), width: 1.6),
                      ),
                      child: Center(
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 9,
                          height: 9,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: on ? accent : Colors.transparent,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text.rich(
                        key: const Key('rules_card_title'),
                        TextSpan(children: [
                          TextSpan(text: T('agree_rules_a'), style: titleStyle),
                          TextSpan(text: T('agree_rules_b'), style: linkTitle, recognizer: _rulesTap),
                        ]),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 6),
                  Text.rich(
                    key: const Key('rules_card_body'),
                    TextSpan(children: [
                      TextSpan(text: T('agree_privacy_a'), style: bodyStyle),
                      TextSpan(text: T('agree_privacy_b'), style: linkBody, recognizer: _privacyTap),
                      TextSpan(text: '.', style: bodyStyle),
                    ]),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
