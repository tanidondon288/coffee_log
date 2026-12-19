import 'package:flutter/material.dart';

import 'screens/map_prototype_screen.dart';

void main() {
  runApp(const CoffeeLogApp());
}

class CoffeeLogApp extends StatelessWidget {
  const CoffeeLogApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'コーヒー記録',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF6F4E37)),
        useMaterial3: true,
      ),
      home: const MapPrototypeScreen(),
    );
  }
}
