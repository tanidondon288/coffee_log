import 'package:flutter/material.dart';

import '../theme.dart';

/// 産地の国旗の絵。country_icons パッケージ（BSD-3-Clause）から取り出したもの。
String flagAsset(String code) => 'assets/flags/$code.png';

/// 国の名前に添える小さな国旗。縦横比は 3:2。
class CountryFlag extends StatelessWidget {
  const CountryFlag(this.code, {super.key, required this.width});

  final String code;
  final double width;

  @override
  Widget build(BuildContext context) {
    // 白い国旗でも形がわかるように、細い線で囲む。
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(border: Border.all(color: AppColors.line)),
      child: Image.asset(
        flagAsset(code),
        width: width,
        height: width * 2 / 3,
        fit: BoxFit.cover,
        excludeFromSemantics: true,
      ),
    );
  }
}
