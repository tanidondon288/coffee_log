import 'package:flutter/material.dart';

import '../theme.dart';

/// 今日飲んだ杯数に応じて中身が増えるカップの絵。3杯でいっぱいになる。
class CoffeeCup extends StatelessWidget {
  const CoffeeCup({super.key, required this.cups, this.size = 120});

  final int cups;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: (cups / 3).clamp(0.0, 1.0)),
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeOutCubic,
        builder: (context, level, _) =>
            CustomPaint(size: Size.square(size), painter: _CupPainter(level)),
      ),
    );
  }
}

class _CupPainter extends CustomPainter {
  const _CupPainter(this.level);

  final double level;

  @override
  void paint(Canvas canvas, Size size) {
    // 100×100 の座標で描いて、大きさに合わせて伸ばす。
    canvas.scale(size.width / 100, size.height / 100);
    final outline = Paint()
      ..color = AppColors.cream
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final cup = Path()
      ..moveTo(16, 38)
      ..lineTo(72, 38)
      ..lineTo(68, 72)
      ..quadraticBezierTo(66, 84, 54, 84)
      ..lineTo(34, 84)
      ..quadraticBezierTo(22, 84, 20, 72)
      ..close();

    canvas.drawPath(cup, Paint()..color = const Color(0x1FFFFFFF));
    if (level > 0) {
      canvas
        ..save()
        ..clipPath(cup);
      final top = 84 - 40 * level;
      canvas
        ..drawRect(
          Rect.fromLTRB(10, top, 80, 90),
          Paint()..color = AppColors.coffee,
        )
        ..drawRect(
          Rect.fromLTRB(10, top, 80, top + 3),
          Paint()..color = const Color(0xFFE3C39A),
        )
        ..restore();
    }
    canvas
      ..drawPath(cup, outline)
      ..drawPath(
        Path()
          ..moveTo(71, 46)
          ..cubicTo(92, 42, 90, 70, 69, 68),
        outline,
      )
      ..drawLine(const Offset(12, 93), const Offset(76, 93), outline);

    // 飲んだ日だけ湯気を出す。
    if (level > 0) {
      final steam = Paint()
        ..color = AppColors.cream.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round;
      for (final x in const [32.0, 44.0, 56.0]) {
        canvas.drawPath(
          Path()
            ..moveTo(x, 29)
            ..cubicTo(x - 6, 22, x + 6, 17, x, 9),
          steam,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_CupPainter oldDelegate) => oldDelegate.level != level;
}
