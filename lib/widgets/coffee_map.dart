import 'dart:convert';
import 'dart:ui' as ui;

import 'package:countries_world_map/data/maps/world_map.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../map_shading.dart';
import '../theme.dart';

/// 産地の国旗の絵。country_icons パッケージ（BSD-3-Clause）から取り出したもの。
String flagAsset(String code) => 'assets/flags/$code.png';

/// 地図の上の1つの国。離れた島は、それぞれ別の [parts] になる。
class MapCountry {
  MapCountry(this.code, this.parts)
    : outline = parts.fold(Path(), (all, p) => all..addPath(p, Offset.zero));

  final String code;
  final List<Path> parts;
  final Path outline;
}

/// 地図の大きさ。国の形はこの大きさに合わせてある。
const mapSize = Size(2000, 857);

/// 世界の国の形。読み取りに時間がかかるので、最初の1回だけ作る。
final List<MapCountry> worldCountries = _readCountries();

List<MapCountry> _readCountries() {
  final json = jsonDecode(SMapWorld.instructions) as Map<String, dynamic>;
  return [
    for (final country in json['i'] as List)
      MapCountry(
        country['u'] as String,
        _readParts((country['i'] as List).cast<String>()),
      ),
  ];
}

/// 「m0.1,0.2」で始点へ移り、「l0.3,0.4」で線を引き、「c」で閉じる。
List<Path> _readParts(List<String> steps) {
  final parts = <Path>[];
  for (final step in steps) {
    if (step == 'c') {
      parts.last.close();
      continue;
    }
    final xy = step.substring(1).split(',');
    final x = double.parse(xy[0]) * mapSize.width;
    final y = double.parse(xy[1]) * mapSize.height;
    if (step[0] == 'm') {
      parts.add(Path()..moveTo(x, y));
    } else {
      parts.last.lineTo(x, y);
    }
  }
  return parts;
}

/// 世界地図。[shares] の割合が大きい国ほど濃く塗る。
class CoffeeMap extends StatefulWidget {
  const CoffeeMap({
    super.key,
    required this.shares,
    required this.useFlags,
    required this.selected,
    required this.onTap,
  });

  /// 国ごとの杯数。いちばん多い国を 1 としたときの割合。
  final Map<String, double> shares;

  /// 国旗の柄で塗るか、茶色の濃淡で塗るか。
  final bool useFlags;
  final String? selected;

  /// 押した国のコード。海を押したときは null。
  final ValueChanged<String?> onTap;

  @override
  State<CoffeeMap> createState() => _CoffeeMapState();
}

class _CoffeeMapState extends State<CoffeeMap> {
  final Map<String, ui.Image> _flags = {};
  final Set<String> _requested = {};

  @override
  void initState() {
    super.initState();
    _loadFlags();
  }

  @override
  void didUpdateWidget(CoffeeMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    _loadFlags();
  }

  @override
  void dispose() {
    for (final image in _flags.values) {
      image.dispose();
    }
    super.dispose();
  }

  /// 使う国旗だけを読み込む。読み込めるまでは茶色で塗っておく。
  void _loadFlags() {
    if (!widget.useFlags) return;
    for (final code in widget.shares.keys) {
      if (_requested.add(code)) _loadFlag(code);
    }
  }

  Future<void> _loadFlag(String code) async {
    try {
      final data = await rootBundle.load(flagAsset(code));
      final image = await decodeImageFromList(data.buffer.asUint8List());
      if (!mounted) return image.dispose();
      setState(() => _flags[code] = image);
    } catch (error) {
      _requested.remove(code); // 次に描き直すときに、もう一度試す。
      debugPrint('国旗を読み込めませんでした: $code $error');
    }
  }

  void _handleTap(Offset position, Size size) {
    final point = position * (mapSize.width / size.width);
    for (final country in worldCountries.reversed) {
      if (country.outline.contains(point)) return widget.onTap(country.code);
    }
    widget.onTap(null);
  }

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: mapSize.aspectRatio,
      child: LayoutBuilder(
        builder: (context, constraints) => GestureDetector(
          onTapUp: (d) => _handleTap(d.localPosition, constraints.biggest),
          child: RepaintBoundary(
            child: CustomPaint(
              size: constraints.biggest,
              isComplex: true,
              painter: _MapPainter(
                shares: widget.shares,
                flags: widget.useFlags ? {..._flags} : const {},
                selected: widget.selected,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MapPainter extends CustomPainter {
  _MapPainter({
    required this.shares,
    required this.flags,
    required this.selected,
  });

  final Map<String, double> shares;
  final Map<String, ui.Image> flags;
  final String? selected;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / mapSize.width);
    MapCountry? selectedFlag;
    for (final country in worldCountries) {
      final share = shares[country.code] ?? 0;
      final flag = share > 0 ? flags[country.code] : null;
      final isSelected = country.code == selected;
      if (flag != null) {
        _paintFlag(canvas, country, flag, share);
        if (isSelected) selectedFlag = country;
      } else {
        canvas.drawPath(
          country.outline,
          Paint()..color = isSelected ? AppColors.forest : shadeFor(share, 1),
        );
      }
    }
    // 国旗の柄を隠さないように、選んだ国は緑の線で囲む。
    if (selectedFlag != null) {
      canvas.drawPath(
        selectedFlag.outline,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..strokeJoin = StrokeJoin.round
          ..color = AppColors.forest,
      );
    }
  }

  /// 国の形に国旗を切り抜く。島が多い国でも柄がわかるように、島ごとに描く。
  void _paintFlag(
    Canvas canvas,
    MapCountry country,
    ui.Image flag,
    double share,
  ) {
    canvas.drawPath(country.outline, Paint()..color = noCupsColor);
    final source = Rect.fromLTWH(
      0,
      0,
      flag.width.toDouble(),
      flag.height.toDouble(),
    );
    final paint = Paint()
      ..filterQuality = FilterQuality.medium
      ..color = Colors.black.withValues(alpha: flagOpacity(share));
    for (final part in country.parts) {
      canvas
        ..save()
        ..clipPath(part)
        ..drawImageRect(flag, source, part.getBounds(), paint)
        ..restore();
    }
    // 白い国旗でも国の形がわかるように、細い線で囲む。
    canvas.drawPath(
      country.outline,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = AppColors.espresso.withValues(alpha: 0.5),
    );
  }

  @override
  bool shouldRepaint(_MapPainter old) =>
      !_sameMap(old.shares, shares) ||
      old.flags.length != flags.length ||
      old.selected != selected;

  static bool _sameMap(Map<String, double> a, Map<String, double> b) =>
      a.length == b.length && a.entries.every((e) => b[e.key] == e.value);
}
