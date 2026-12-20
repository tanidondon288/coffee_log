import 'package:flutter/material.dart';

import '../coffee_countries.dart';
import '../format.dart';
import '../models/coffee_record.dart';
import 'rating_stars.dart';

/// 記録1件の行。
class RecordTile extends StatelessWidget {
  const RecordTile({super.key, required this.record, required this.onTap});

  final CoffeeRecord record;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final origins = record.isOriginUnknown
        ? '原産国不明'
        : record.origins.map(countryName).join('・');
    final details = [
      formatTime(record.drankAt),
      if (record.brewMethod != null) record.brewMethod!.label,
      if (record.place.isNotEmpty) record.place,
    ].join('　');

    return ListTile(
      onTap: onTap,
      title: Text(origins),
      subtitle: Text(
        record.memo.isEmpty ? details : '$details\n${record.memo}',
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      isThreeLine: record.memo.isNotEmpty,
      trailing: record.rating > 0
          ? RatingStars(rating: record.rating, size: 16)
          : null,
    );
  }
}
