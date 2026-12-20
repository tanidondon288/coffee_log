import 'package:flutter/material.dart';

import '../data/record_store.dart';
import 'map_screen.dart';
import 'settings_screen.dart';
import 'stats_screen.dart';
import 'top_screen.dart';

/// 下のメニューで「ホーム」「マップ」「統計」「設定」を切り替える。
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.store,
    this.initialTab = 0,
    this.onTabChanged,
  });

  final RecordStore store;
  final int initialTab;
  final ValueChanged<int>? onTabChanged;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late int _index = widget.initialTab;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          TopScreen(store: widget.store),
          MapScreen(store: widget.store),
          StatsScreen(store: widget.store),
          SettingsScreen(store: widget.store),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) {
          setState(() => _index = i);
          widget.onTabChanged?.call(i);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'ホーム',
          ),
          NavigationDestination(icon: Icon(Icons.public), label: 'マップ'),
          NavigationDestination(icon: Icon(Icons.bar_chart), label: '統計'),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: '設定',
          ),
        ],
      ),
    );
  }
}
