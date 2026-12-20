import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

/// 端末の画像を1枚選ぶ。保存する量を抑えるため、長い辺を 1280 までに縮める。
/// 選ばずに閉じたときは null。
Future<Uint8List?> pickImageFromDevice() async {
  final file = await ImagePicker().pickImage(
    source: ImageSource.gallery,
    maxWidth: 1280,
    maxHeight: 1280,
    imageQuality: 80,
  );
  return file?.readAsBytes();
}
