import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'data/record_store.dart';
import 'screens/home_screen.dart';
import 'theme.dart';
import 'update/app_updater.dart';
import 'update/update_platform.dart';

void main() {
  final store = RecordStore()..load();
  final navigator = GlobalKey<NavigatorState>();
  final platform = UpdatePlatform();
  runApp(
    CoffeeLogApp(
      store: store,
      navigatorKey: navigator,
      initialTab: platform.savedTab,
      onTabChanged: (i) => platform.savedTab = i,
    ),
  );
  AppUpdater(
    build: const String.fromEnvironment('BUILD'),
    platform: platform,
    // 記録の入力や確認の画面を開いている間は、入れ替えない。
    isIdle: () => navigator.currentState?.canPop() == false,
  ).start();
}

class CoffeeLogApp extends StatelessWidget {
  const CoffeeLogApp({
    super.key,
    required this.store,
    this.navigatorKey,
    this.initialTab = 0,
    this.onTabChanged,
  });

  final RecordStore store;
  final GlobalKey<NavigatorState>? navigatorKey;
  final int initialTab;
  final ValueChanged<int>? onTabChanged;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      title: 'コーヒー記録',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ja'),
      supportedLocales: const [Locale('ja')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: buildAppTheme(),
      home: HomeScreen(
        store: store,
        initialTab: initialTab,
        onTabChanged: onTabChanged,
      ),
    );
  }
}
