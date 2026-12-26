import 'package:flutter/material.dart';
import 'widgets.dart';
import 'moments.dart';

/// بلوك تفكير المساعد: مقفول افتراضيًا، سطر فيه العنوان والمدة ومعاينة قصيرة،
/// وبيفتح بالضغط على نص التفكير الكامل. الشيمر بيعدّي على العنوان وهو لسه
/// بيستقبل، وبيوقف أول ما الرد يبدأ.
///
/// قواعد الظهور: لو المدة أقل من ٤٠٠ مللي البلوك مابيتعرضش خالص (التفكير
/// القصير ضوضاء)، ولو النص أقل من ٨٠ حرف بيعرض العنوان والمدة بس من غير نص.
class ChatReasoning extends StatefulWidget {
  final String text;
  final int? ms;
  final DateTime? started;
  final bool live;
  final bool cut;
  const ChatReasoning({
    super.key,
    required this.text,
    this.ms,
    this.started,
    this.live = false,
    this.cut = false,
  });

  @override
  State<ChatReasoning> createState() => _ChatReasoningState();
}

class _ChatReasoningState extends State<ChatReasoning>
    with SingleTickerProviderStateMixin {
  bool _open = false;
  late final AnimationController _shimmer = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  @override
  void initState() {
    super.initState();
    if (widget.live) _shimmer.repeat();
  }

  @override
  void didUpdateWidget(ChatReasoning old) {
    super.didUpdateWidget(old);
    if (widget.live && !_shimmer.isAnimating) {
      _shimmer.repeat();
    } else if (!widget.live && _shimmer.isAnimating) {
      _shimmer.stop();
    }
  }

  @override
  void dispose() {
    _shimmer.dispose();
    super.dispose();
  }

  String get _duration {
    final ms = widget.ms;
    if (ms != null) {
      if (ms < 1000) return '${ms}ms';
      return '${(ms / 1000).round()}s';
    }
    final start = widget.started;
    if (start == null) return '';
    final secs = DateTime.now().difference(start).inSeconds;
    return '${secs < 1 ? 1 : secs}s';
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final dark = t.brightness == Brightness.dark;
    // التفكير القصير مش بلوك
    if (widget.ms != null && widget.ms! < 400) return const SizedBox.shrink();
    if (widget.text.trim().isEmpty && !widget.live) return const SizedBox.shrink();
    final short = widget.text.trim().length < 80;
    final accent = kMoment;
    final sub = t.hintColor;
    final title = widget.live ? 'بيفكر…' : 'التفكير';
    final preview = widget.text.replaceAll(RegExp(r'\s+'), ' ').trim();

    final head = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Title(text: title, shimmer: widget.live, color: accent, anim: _shimmer),
        const SizedBox(width: 8),
        Text(
          _duration,
          style: TextStyle(
            fontSize: 11.5,
            height: 1.2,
            color: sub,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        if (!short && !widget.live) ...[
          const SizedBox(width: 6),
          Icon(
            _open ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
            size: 16,
            color: sub,
          ),
        ],
      ],
    );

    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        head,
        if (!short) ...[
          const SizedBox(height: 4),
          if (_open)
            Text(
              widget.text.trim(),
              style: TextStyle(fontSize: 12.5, height: 1.55, color: sub),
            )
          else
            Text(
              preview,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12.5, height: 1.4, color: sub),
            ),
        ],
        if (widget.cut) ...[
          const SizedBox(height: 4),
          Text(
            'التفكير مختصر',
            style: TextStyle(fontSize: 10.5, color: sub.withValues(alpha: .8)),
          ),
        ],
      ],
    );

    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: 6, start: 2, end: 2),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: short ? null : () => setState(() => _open = !_open),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 330),
          padding: const EdgeInsets.fromLTRB(11, 8, 11, 9),
          decoration: BoxDecoration(
            color: dark
                ? Colors.white.withValues(alpha: .04)
                : Colors.black.withValues(alpha: .035),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: t.dividerColor),
          ),
          child: body,
        ),
      ),
    );
  }
}

/// العنوان بلمعة دهبي بتعدي عليه وهو بيستقبل، وسادة لما يخلص.
class _Title extends StatelessWidget {
  final String text;
  final bool shimmer;
  final Color color;
  final Animation<double> anim;
  const _Title({
    required this.text,
    required this.shimmer,
    required this.color,
    required this.anim,
  });

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: 12.5,
      height: 1.2,
      fontWeight: FontWeight.w700,
      color: color,
    );
    if (!shimmer) return Text(text, style: style);
    return AnimatedBuilder(
      animation: anim,
      builder: (_, __) {
        final x = anim.value * 3 - 1.5;
        return ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (r) => LinearGradient(
            begin: Alignment(x - 1, 0),
            end: Alignment(x + 1, 0),
            colors: [
              color.withValues(alpha: .35),
              color,
              color.withValues(alpha: .35),
            ],
            stops: const [.25, .5, .75],
          ).createShader(r),
          child: Text(text, style: style),
        );
      },
    );
  }
}
