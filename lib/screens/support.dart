import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../api.dart';
import '../widgets.dart';
import '../glass_theme.dart';

/// شات البلاغات: شات مستقل عن المساعد. العضو بيكتب مشكلته هنا،
/// والبلاغ بيتسجل على السيرفر، ورد الـ AI (لو الرد الآلي شغال) بيظهر في نفس الشات.
class SupportScreen extends StatefulWidget {
  const SupportScreen({super.key, this.previewMessages});
  /// للمعاينة بس: رسايل ثابتة بدل الشبكة.
  final List<Map<String, dynamic>>? previewMessages;
  @override
  State<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends State<SupportScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  List<Map<String, dynamic>> msgs = [];
  int? convId;
  bool busy = false;
  String? err;

  @override
  void initState() {
    super.initState();
    if (widget.previewMessages != null) {
      msgs = List<Map<String, dynamic>>.from(widget.previewMessages!);
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final s = context.read<AppState>();
    try {
      convId ??= await s.api.supportConversation();
      final m = await s.api.aiMessages(convId!);
      if (!mounted) return;
      setState(() => msgs = m);
    } catch (_) {}
  }

  Future<void> _send() async {
    final s = context.read<AppState>();
    final text = _input.text.trim();
    if (busy || text.isEmpty) return;
    setState(() { busy = true; err = null; });
    _input.clear();
    try {
      await s.api.supportSend(text);
      if (!mounted) return;
      setState(() => msgs = [
            ...msgs,
            {'role': 'user', 'content': text, 'created_at': DateTime.now().toIso8601String()},
          ]);
      _down();
      // الرد الآلي بيتكتب على السيرفر بعد التقييم، فبنستنى شوية ونعيد القراءة.
      for (var i = 0; i < 10; i++) {
        await Future.delayed(const Duration(seconds: 2));
        if (!mounted) return;
        final m = await s.api.aiMessages(convId!);
        final hasReply = m.isNotEmpty && m.last['role'] == 'assistant';
        if (m.length > msgs.length) setState(() => msgs = m);
        if (hasReply && m.length > msgs.length - 1) {
          if (m.length >= msgs.length) setState(() => msgs = m);
          break;
        }
      }
      await _load();
    } catch (e) {
      final code = e is ApiError ? e.code : 'error';
      if (!mounted) return;
      setState(() => err = code == 'too_short' ? 'اكتب مشكلتك بسطرين على الأقل' : 'حصل خطأ، جرب تاني');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void _down() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) _scroll.jumpTo(0);
    });
  }

  Widget _bubble(Map<String, dynamic> m) {
    final t = Theme.of(context);
    final mine = '${m['role']}' == 'user';
    final body = '${m['content'] ?? ''}';
    return Align(
      alignment: mine ? Alignment.centerLeft : Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: mine
            ? const EdgeInsets.fromLTRB(14, 11, 14, 11)
            : const EdgeInsets.fromLTRB(2, 6, 2, 6),
        constraints: const BoxConstraints(maxWidth: 310),
        decoration: mine
            ? BoxDecoration(
                color: const Color(0xFF3A4356),
                borderRadius: BorderRadius.circular(18),
              )
            : null,
        child: Text(
          body,
          textDirection: TextDirection.rtl,
          style: TextStyle(
            fontSize: 14.5,
            height: 1.55,
            fontWeight: FontWeight.w500,
            color: mine ? Colors.white : t.colorScheme.onSurface,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GlassBackground(
        child: SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 6, 16, 8),
              child: Row(children: [
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_forward_rounded),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('البلاغات',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 2),
                    Text('اكتب مشكلتك وهنرد عليك هنا',
                        style: TextStyle(fontSize: 11.5, color: t.hintColor, fontWeight: FontWeight.w400)),
                  ]),
                ),
              ]),
            ),
            const Divider(height: 1),
            Expanded(
              child: msgs.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 34),
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          Icon(Icons.support_agent_rounded, size: 44, color: t.hintColor),
                          const SizedBox(height: 12),
                          const Text('قولنا إيه اللي حصل',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                          const SizedBox(height: 6),
                          Text('اكتب مشكلتك أو اقتراحك تحت، وهيتسجل بلاغ وهنرد عليك هنا.',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 12.5, height: 1.6, color: t.hintColor)),
                        ]),
                      ),
                    )
                  : ListView.builder(
                      controller: _scroll,
                      reverse: true,
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                      itemCount: msgs.length,
                      itemBuilder: (c, i) => _bubble(msgs[msgs.length - 1 - i]),
                    ),
            ),
            if (busy)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text('بنتابع بلاغك…', style: TextStyle(fontSize: 12, color: t.hintColor)),
              ),
            if (err != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(err!, style: TextStyle(fontSize: 12, color: t.colorScheme.error)),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
              child: Row(children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: t.colorScheme.surfaceContainerHighest.withValues(alpha: .55),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    child: TextField(
                      controller: _input,
                      minLines: 1,
                      maxLines: 4,
                      textDirection: TextDirection.rtl,
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        hintText: 'اكتب بلاغك…',
                        isDense: true,
                      ),
                      onSubmitted: (_) => _send(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: busy ? null : _send,
                  icon: const Icon(Icons.arrow_upward_rounded),
                ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
