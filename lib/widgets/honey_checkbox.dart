import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// A bespoke animated checkbox — fills with the honey gradient and draws a
/// check on completion, with a satisfying pop. The completion animation the
/// brief calls for.
class HoneyCheckbox extends StatefulWidget {
  final bool value;
  final ValueChanged<bool> onChanged;
  final double size;

  const HoneyCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
    this.size = 26,
  });

  @override
  State<HoneyCheckbox> createState() => _HoneyCheckboxState();
}

class _HoneyCheckboxState extends State<HoneyCheckbox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _pop;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
      value: widget.value ? 1 : 0,
    );
    _pop = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.25), weight: 40),
      TweenSequenceItem(tween: Tween(begin: 1.25, end: 1.0), weight: 60),
    ]).animate(
        CurvedAnimation(parent: _controller, curve: Curves.easeOut));
  }

  @override
  void didUpdateWidget(covariant HoneyCheckbox old) {
    super.didUpdateWidget(old);
    if (widget.value != old.value) {
      widget.value ? _controller.forward() : _controller.reverse();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => widget.onChanged(!widget.value),
      behavior: HitTestBehavior.opaque,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = _controller.value;
          return Transform.scale(
            scale: widget.value ? _pop.value : 1,
            child: Container(
              width: widget.size,
              height: widget.size,
              decoration: BoxDecoration(
                gradient: t > 0.05 ? AppGradients.honey : null,
                color: t > 0.05 ? null : Colors.transparent,
                borderRadius: BorderRadius.circular(AppRadius.sm),
                border: Border.all(
                  color: Color.lerp(
                      AppColors.borderStrong, AppColors.honey, t)!,
                  width: 2,
                ),
                boxShadow: t > 0.5
                    ? AppShadows.glow(AppColors.honey, opacity: 0.4)
                    : null,
              ),
              child: t > 0.3
                  ? CustomPaint(
                      painter: _CheckPainter(progress: t),
                    )
                  : null,
            ),
          );
        },
      ),
    );
  }
}

class _CheckPainter extends CustomPainter {
  final double progress;
  _CheckPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.textOnHoney
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final w = size.width, h = size.height;
    final p1 = Offset(w * 0.26, h * 0.52);
    final p2 = Offset(w * 0.44, h * 0.68);
    final p3 = Offset(w * 0.74, h * 0.34);

    // Draw the tick progressively for a "written" feel.
    final draw = ((progress - 0.3) / 0.7).clamp(0.0, 1.0);
    final path = Path()..moveTo(p1.dx, p1.dy);
    if (draw < 0.5) {
      final t = draw / 0.5;
      path.lineTo(
          p1.dx + (p2.dx - p1.dx) * t, p1.dy + (p2.dy - p1.dy) * t);
    } else {
      path.lineTo(p2.dx, p2.dy);
      final t = (draw - 0.5) / 0.5;
      path.lineTo(
          p2.dx + (p3.dx - p2.dx) * t, p2.dy + (p3.dy - p2.dy) * t);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _CheckPainter old) =>
      old.progress != progress;
}
