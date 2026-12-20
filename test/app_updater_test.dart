import 'dart:async';

import 'package:coffee_log/update/app_updater.dart';
import 'package:coffee_log/update/update_platform.dart';
import 'package:flutter_test/flutter_test.dart';

class FakePlatform implements UpdatePlatform {
  String? latest = '2';
  bool tried = false;
  int downloads = 0;
  final reloads = <String>[];
  void Function()? onDownload;

  @override
  int savedTab = 0;

  @override
  Future<String?> latestBuild() async => latest;

  @override
  bool justTried(String build) => tried;

  @override
  Future<void> download() async {
    downloads++;
    onDownload?.call();
  }

  @override
  void reload(String build) => reloads.add(build);
}

void main() {
  late FakePlatform platform;
  late bool idle;
  late AppUpdater updater;

  setUp(() {
    platform = FakePlatform();
    idle = true;
    updater = AppUpdater(build: '1', platform: platform, isIdle: () => idle);
  });

  test('a new version is downloaded and opened', () async {
    await updater.check();
    expect(platform.downloads, 1);
    expect(platform.reloads, ['2']);
  });

  test('nothing happens on the same version or right after a try', () async {
    platform.latest = '1';
    await updater.check();
    platform
      ..latest = '2'
      ..tried = true;
    await updater.check();
    expect(platform.downloads, 0);
    expect(platform.reloads, isEmpty);
  });

  test('typing that starts during the download is not lost', () async {
    platform.onDownload = () => idle = false;
    await updater.check();
    await updater.check();
    expect(platform.reloads, isEmpty);

    idle = true;
    await updater.check();
    expect(platform.reloads, ['2']);
    expect(platform.downloads, 1);
  });

  test('a running backup is not interrupted', () async {
    final backup = Completer<void>();
    final held = AppUpdater.hold(() => backup.future);
    await updater.check();
    expect(platform.reloads, isEmpty);

    backup.complete();
    await held;
    await updater.check();
    expect(platform.reloads, ['2']);
  });

  test('being offline is not an error', () async {
    platform.onDownload = () => throw StateError('offline');
    await updater.check();
    expect(platform.reloads, isEmpty);
  });
}
