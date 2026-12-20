import 'update_platform.dart';

/// ブラウザ以外では、何もしない。
class PlatformUpdate implements UpdatePlatform {
  @override
  int savedTab = 0;

  @override
  Future<String?> latestBuild() async => null;

  @override
  bool justTried(String build) => false;

  @override
  Future<void> download() async {}

  @override
  void reload(String build) {}
}
