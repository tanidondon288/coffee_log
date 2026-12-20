import 'package:flutter/material.dart';

import '../coffee_countries.dart';
import '../models/coffee_record.dart';
import '../theme.dart';

/// 原産国を選ぶ、または外す。「不明」とほかの国は一緒に選べない。
Set<String> toggleOrigin(Set<String> origins, String code, bool selected) {
  if (!selected) return {...origins}..remove(code);
  if (code == unknownOrigin) return {unknownOrigin};
  return {...origins, code}..remove(unknownOrigin);
}

/// 地域ごとに並んだ国から原産国を選ぶ画面。「決定」で選んだ国を返す。
class OriginPickerScreen extends StatefulWidget {
  const OriginPickerScreen({super.key, required this.selected});

  final Set<String> selected;

  @override
  State<OriginPickerScreen> createState() => _OriginPickerScreenState();
}

class _OriginPickerScreenState extends State<OriginPickerScreen> {
  late Set<String> _origins = {...widget.selected}..remove(unknownOrigin);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('原産国を選ぶ'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilledButton(
              onPressed: () => Navigator.of(context).pop(_origins),
              child: const Text('決定'),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          const Text(
            'ブレンドのときは、いくつでも選べます',
            style: TextStyle(color: AppColors.mutedText),
          ),
          for (final region in coffeeRegions.entries) ...[
            Padding(
              padding: const EdgeInsets.only(top: 20, bottom: 8),
              child: Text(region.key, style: theme.textTheme.titleSmall),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 0,
              children: [
                for (final code in region.value)
                  FilterChip(
                    label: Text(countryName(code)),
                    selected: _origins.contains(code),
                    onSelected: (v) => setState(
                      () => _origins = toggleOrigin(_origins, code, v),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
