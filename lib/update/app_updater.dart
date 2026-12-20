import 'dart:async';

import 'package:flutter/widgets.dart';

import 'update_platform.dart';

/// 新しい版が公開されていたら、操作のじゃまにならないときに自動で入れ替える。
class AppUpdater {
  AppUpdater({
    required this.build,
    required this.platform,
    required this.isIdle,
  });

  /// 今動いている版の番号。手元で動かしているときは空。
  final String build;
  final UpdatePlatform platform;

  /// 入力の途中などではなく、読み込み直しても困らないか。
  final bool Function() isIdle;

  static const _interval = Duration(minutes: 1);
  static int _holds = 0;

  bool _checking = false;

  /// ダウンロードが済んだ版。入れ替えを待つ間に、同じものを取り直さない。
  String? _ready;

  /// [action] が終わるまで、入れ替えを待たせる。
  static Future<T> hold<T>(Future<T> Function() action) async {
    _holds++;
    try {
      return await action();
    } finally {
      _holds--;
    }
  }

  /// 起動時、アプリに戻ってきたとき、開いている間は1分ごとに確かめる。
  void start() {
    if (build.isEmpty) return;
    AppLifecycleListener(onResume: check);
    Timer.periodic(_interval, (_) {
      final state = WidgetsBinding.instance.lifecycleState;
      if (state != AppLifecycleState.hidden) check();
    });
    // 最初の画面が出てからでないと、入力中かどうかがわからない。
    WidgetsBinding.instance.addPostFrameCallback((_) => check());
  }

  Future<void> check() async {
    if (_checking || !_canReload) return;
    _checking = true;
    try {
      final latest = await platform.latestBuild();
      if (latest == null || latest == build || platform.justTried(latest)) {
        return;
      }
      if (_ready != latest) {
        await platform.download();
        _ready = latest;
      }
      // ダウンロードの間に入力を始めていたら、次の機会に回す。
      if (_canReload) platform.reload(latest);
    } catch (error) {
      // 電波がないときなど。次の機会にまた確かめる。
      debugPrint('更新を確かめられませんでした: $error');
    } finally {
      _checking = false;
    }
  }

  bool get _canReload => _holds == 0 && isIdle();
}
