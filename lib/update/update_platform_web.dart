import 'dart:convert';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

import 'update_platform.dart';

class PlatformUpdate implements UpdatePlatform {
  static const _triedKey = 'update_tried';
  static const _tabKey = 'open_tab';

  /// 公開先のファイルがそろうまで、最大10分ほどかかることがある。
  static const _retryAfter = Duration(minutes: 10);

  /// 版が変わると中身が変わるのに、名前は変わらないファイル。
  static const _files = [
    './',
    'flutter_bootstrap.js',
    'main.dart.js',
    'assets/AssetManifest.bin.json',
    'assets/FontManifest.json',
    'assets/fonts/MaterialIcons-Regular.otf',
  ];

  Future<web.Response> _fetch(String file, String cache) async {
    final response = await web.window
        .fetch(file.toJS, web.RequestInit(cache: cache))
        .toDart;
    if (!response.ok) throw StateError('$file: ${response.status}');
    return response;
  }

  @override
  Future<String?> latestBuild() async {
    final response = await _fetch('version.json', 'no-store');
    final json = jsonDecode((await response.text().toDart).toDart) as Map;
    return json['build_number'] as String?;
  }

  @override
  Future<void> download() async {
    // 'reload' で取ると、ブラウザが使い回す古いファイルも新しくなる。
    await Future.wait([
      for (final file in _files)
        _fetch(file, 'reload').then((r) => r.arrayBuffer().toDart),
    ]);
  }

  @override
  bool justTried(String build) {
    final tried = web.window.sessionStorage.getItem(_triedKey)?.split(' ');
    if (tried == null || tried.length != 2 || tried[0] != build) return false;
    final at = DateTime.fromMillisecondsSinceEpoch(int.parse(tried[1]));
    return DateTime.now().difference(at) < _retryAfter;
  }

  @override
  void reload(String build) {
    final now = DateTime.now().millisecondsSinceEpoch;
    web.window.sessionStorage.setItem(_triedKey, '$build $now');
    web.window.location.reload();
  }

  @override
  int get savedTab =>
      int.tryParse(web.window.sessionStorage.getItem(_tabKey) ?? '') ?? 0;

  @override
  set savedTab(int index) =>
      web.window.sessionStorage.setItem(_tabKey, '$index');
}
