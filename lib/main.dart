import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'data/record_store.dart';
import 'screens/home_screen.dart';

void main() {
  final store = RecordStore()..load();
  runApp(CoffeeLogApp(store: store));
}

class CoffeeLogApp extends StatelessWidget {
  const CoffeeLogApp({super.key, required this.store});

  final RecordStore store;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'コーヒー記録',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ja'),
      supportedLocales: const [Locale('ja')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF6F4E37)),
        useMaterial3: true,
      ),
      home: HomeScreen(store: store),
    );
  }
}
