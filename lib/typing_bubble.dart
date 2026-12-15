import 'package:flutter/material.dart';

/// فقاعة «بيكتب»: تلات نقط بتنبض ورا بعض جوه فقاعة بنفس شكل الرسالة المستلمة.
class TypingBubble extends StatefulWidget {
  const TypingBubble({super.key, this.name, this.dark = true});

  /// اسم اللي بيكتب، بيظهر في الجروبات بس.
  final String? name;
  final bool dark;

  @override
  State<TypingBubble> createState() => _TypingBubbleState();
}

class _TypingBubbleState extends State<TypingBubble> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1150),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bg = widget.dark ? const Color(0xFF1E2130) : const Color(0xFFF1F3F7);
    final dot = (widget.dark ? Colors.white : Colors.black).withValues(alpha: 0.6);
    final showName = widget.name != null && widget.name!.trim().isNotEmpty;
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 2, 4, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showName)
              Padding(
                padding: const EdgeInsets.only(bottom: 4, left: 8, right: 8),
                child: Text(
                  widget.name!,
                  style: TextStyle(fontSize: 11.5, color: Theme.of(context).hintColor),
                ),
              ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 15),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: const BorderRadiusDirectional.only(
                  topStart: Radius.circular(18),
                  topEnd: Radius.circular(18),
                  bottomEnd: Radius.circular(18),
                  bottomStart: Radius.circular(6),
                ),
              ),
              child: AnimatedBuilder(
                animation: _c,
                builder: (_, __) => Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(3, (i) {
                    // كل نقطة بتطلع وتنزل بعد اللي قبلها بشوية.
                    final phase = (_c.value - i * 0.16) % 1.0;
                    final wave = phase < 0.5 ? phase * 2 : (1 - phase) * 2;
                    return Padding(
                      padding: EdgeInsetsDirectional.only(end: i == 2 ? 0 : 6),
                      child: Opacity(
                        opacity: 0.32 + 0.5 * wave,
                        child: Transform.scale(
                          scale: 0.9 + 0.16 * wave,
                          child: Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
