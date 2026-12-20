import 'package:flutter/material.dart';

import '../theme.dart';

const Color starColor = Color(0xFFE0A526);

/// 星1〜5の表示。[onChanged] を渡すとタップで選べる（同じ星をもう一度で未評価）。
class RatingStars extends StatelessWidget {
  const RatingStars({
    super.key,
    required this.rating,
    this.onChanged,
    this.size = 18,
  });

  final int rating;
  final ValueChanged<int>? onChanged;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= 5; i++)
          onChanged == null
              ? Icon(_icon(i), size: size, color: starColor)
              : IconButton(
                  tooltip: '星$i',
                  iconSize: size,
                  visualDensity: VisualDensity.compact,
                  icon: Icon(_icon(i), color: starColor),
                  onPressed: () => onChanged!(rating == i ? 0 : i),
                ),
      ],
    );
  }

  IconData _icon(int i) => i <= rating ? Icons.star : Icons.star_border;
}

/// 平均の評価を、小数の分まで星に色を付けて見せる。4.5 なら5つ目の星は半分。
class AverageStars extends StatelessWidget {
  const AverageStars(this.average, {super.key, this.size = 18});

  final double average;
  final double size;

  @override
  Widget build(BuildContext context) {
    Widget stars(Color color) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 5; i++) Icon(Icons.star, size: size, color: color),
      ],
    );
    return Semantics(
      label: '星${average.toStringAsFixed(1)}',
      child: Stack(
        children: [
          stars(AppColors.line),
          ClipRect(
            clipper: _LeftPart((average / 5).clamp(0.0, 1.0)),
            child: stars(starColor),
          ),
        ],
      ),
    );
  }
}

/// 左から [share] の割合だけを残す。
class _LeftPart extends CustomClipper<Rect> {
  const _LeftPart(this.share);

  final double share;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTWH(0, 0, size.width * share, size.height);

  @override
  bool shouldReclip(_LeftPart old) => old.share != share;
}
