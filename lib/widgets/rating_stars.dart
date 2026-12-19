import 'package:flutter/material.dart';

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
