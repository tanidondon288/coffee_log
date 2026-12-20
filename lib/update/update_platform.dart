import 'update_platform_stub.dart'
    if (dart.library.js_interop) 'update_platform_web.dart'
    as impl;

/// 版の確認と入れ替えのうち、ブラウザに頼む部分。
abstract class UpdatePlatform {
  factory UpdatePlatform() = impl.PlatformUpdate;

  /// 公開されている版の番号。わからなければ null。
  Future<String?> latestBuild();

  /// この版への入れ替えを試したばかりか。読み込み直しの繰り返しを防ぐ。
  bool justTried(String build);

  /// 新しい版のファイルを取り込む。
  Future<void> download();

  void reload(String build);

  /// 読み込み直しても同じ画面に戻れるように、開いているタブを覚えておく。
  int get savedTab;
  set savedTab(int index);
}
