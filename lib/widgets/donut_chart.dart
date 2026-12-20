import 'dart:math';

import 'package:flutter/material.dart';

/// 割合を輪で見せるグラフ。真上から右回りに並べ、まん中に [child] を置く。
class DonutChart extends StatelessWidget {
  const DonutChart({
    super.key,
    required this.slices,
    required this.size,
    required this.child,
  });

  final List<({Color color, double value})> slices;
  final double size;
  final Widget child;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _DonutPainter(slices),
    child: SizedBox.square(
      dimension: size,
      child: Center(child: child),
    ),
  );
}

class _DonutPainter extends CustomPainter {
  _DonutPainter(this.slices);

  final List<({Color color, double value})> slices;

  static const _thickness = 28.0;
  static const _gap = 3.0;

  @override
  void paint(Canvas canvas, Size size) {
    final total = slices.fold(0.0, (sum, s) => sum + s.value);
    if (total <= 0) return;
    final radius = (size.shortestSide - _thickness) / 2;
    final rect = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: radius,
    );
    final gap = slices.length > 1 ? _gap / radius : 0.0;
    var start = -pi / 2;
    for (final s in slices) {
      final sweep = 2 * pi * s.value / total;
      canvas.drawArc(
        rect,
        start + gap / 2,
        max(sweep - gap, 0.01), // とても小さい割合でも、線として残す。
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = _thickness
          ..color = s.color,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) => true;
}
