import 'package:flutter/material.dart';

import '../coffee_countries.dart';
import '../data/image_storage.dart';
import '../format.dart';
import '../models/coffee_record.dart';
import 'record_image.dart';
import 'rating_stars.dart';

/// 記録1件の行。
class RecordTile extends StatelessWidget {
  const RecordTile({
    super.key,
    required this.record,
    required this.images,
    required this.onTap,
  });

  final CoffeeRecord record;
  final ImageStorage images;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final origins = record.isOriginUnknown
        ? '原産国不明'
        : record.origins.map(countryName).join('・');
    final details = [
      formatTime(record.drankAt),
      if (record.roast != null) record.roast!.label,
      if (record.brewMethod != null) record.brewMethod!.label,
      if (record.place.isNotEmpty) record.place,
    ].join('　');

    return ListTile(
      onTap: onTap,
      leading: record.imageId == null
          ? null
          : RecordThumbnail(images: images, imageId: record.imageId!),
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
