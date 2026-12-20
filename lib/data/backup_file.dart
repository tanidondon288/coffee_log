import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:share_plus/share_plus.dart';

/// バックアップを端末に渡す。iPhone では共有の画面が開き、
/// 共有できないブラウザではダウンロードになる。
Future<void> saveBackupFile(Uint8List bytes, String name) async {
  await SharePlus.instance.share(
    ShareParams(
      files: [XFile.fromData(bytes, mimeType: 'application/json', name: name)],
      fileNameOverrides: [name],
    ),
  );
}

/// バックアップのファイルを1つ選ぶ。選ばずに閉じたときは null。
Future<Uint8List?> openBackupFile() async {
  final file = await openFile(
    acceptedTypeGroups: const [
      XTypeGroup(
        label: 'バックアップ',
        extensions: ['json'],
        mimeTypes: ['application/json'],
        uniformTypeIdentifiers: ['public.json'],
      ),
    ],
  );
  return file?.readAsBytes();
}
