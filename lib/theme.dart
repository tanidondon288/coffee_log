import 'package:flutter/material.dart';

/// アプリ全体の配色。クリーム色の地に、焦げ茶と深緑。
abstract final class AppColors {
  static const cream = Color(0xFFFBF5EA);
  static const card = Color(0xFFFFFDF8);
  static const line = Color(0xFFE9DDC9);
  static const espresso = Color(0xFF3B2417);
  static const roast = Color(0xFF5C3A25);
  static const mutedText = Color(0xFF7A6555);
  static const forest = Color(0xFF2F5D4A);
  static const coffee = Color(0xFFB9783F);

  /// 杯数ごとのカレンダーの色（0杯、1杯、2杯、3杯以上）。
  static const cupLevels = [
    Color(0xFFF3EADB),
    Color(0xFFE3C39A),
    Color(0xFFB9783F),
    Color(0xFF5C3A25),
  ];

  /// 丸いグラフの色。多い順に使う。色の見え方が違う人でも、隣どうしを見分けられる。
  static const slices = [
    Color(0xFF5C3A25),
    Color(0xFFD99A3D),
    Color(0xFF2F5D4A),
    Color(0xFFC56A45),
    Color(0xFF3F7F99),
  ];
  static const otherSlice = Color(0xFFA3978A);
  static const unknownSlice = Color(0xFFDDD2C1);
}

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.forest,
    primary: AppColors.forest,
    surface: AppColors.cream,
    onSurface: AppColors.espresso,
    onSurfaceVariant: AppColors.mutedText,
    surfaceContainerHighest: AppColors.line,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.cream,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.cream,
      foregroundColor: AppColors.espresso,
      surfaceTintColor: Colors.transparent,
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: AppColors.forest,
      foregroundColor: Colors.white,
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: AppColors.card,
      indicatorColor: Color(0xFFD9E6DC),
      surfaceTintColor: Colors.transparent,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.card,
      surfaceTintColor: Colors.transparent,
    ),
  );
}
