import 'package:countries_world_map/countries_world_map.dart';
import 'package:countries_world_map/data/maps/world_map.dart';
import 'package:flutter/material.dart';

import '../coffee_countries.dart';
import '../map_shading.dart';

/// Step 1 of the build order: the world map on its own, with sample counts,
/// to check that drawing and colouring work in the browser.
class MapPrototypeScreen extends StatefulWidget {
  const MapPrototypeScreen({super.key});

  @override
  State<MapPrototypeScreen> createState() => _MapPrototypeScreenState();
}

class _MapPrototypeScreenState extends State<MapPrototypeScreen> {
  /// Sample cups per country, including split blend cups (1/2, 1/3).
  static const Map<String, double> sampleCups = {
    'br': 12,
    'et': 7.5,
    'co': 5 + 1 / 3,
    'ke': 3,
    'gt': 2,
    'id': 1.5,
    'vn': 1 / 3,
  };

  String? _tapped;

  @override
  Widget build(BuildContext context) {
    final colors = shadeMap(sampleCups);
    final sorted = sampleCups.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Scaffold(
      appBar: AppBar(title: const Text('コーヒーマップ（試作）')),
      body: Column(
        children: [
          Expanded(
            child: InteractiveViewer(
              maxScale: 20,
              child: Center(
                child: SimpleMap(
                  instructions: SMapWorld.instructions,
                  defaultColor: noCupsColor,
                  colors: colors,
                  callback: (id, name, tapDetails) {
                    setState(() => _tapped = id);
                  },
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              _tapped == null
                  ? '国をタップすると杯数が出ます'
                  : '${countryName(_tapped!)}：'
                        '${formatCups(sampleCups[_tapped] ?? 0)}杯',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Wrap(
              spacing: 16,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                for (final e in sorted)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(
                          color: colors[e.key],
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text('${countryName(e.key)} ${formatCups(e.value)}杯'),
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}
