import 'package:flutter/material.dart';

import '../data/record_store.dart';
import 'map_prototype_screen.dart';
import 'record_list_screen.dart';

/// 下のメニューで「記録」と「マップ」を切り替える。
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.store});

  final RecordStore store;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          RecordListScreen(store: widget.store),
          const MapPrototypeScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.coffee_outlined),
            selectedIcon: Icon(Icons.coffee),
            label: '記録',
          ),
          NavigationDestination(
            icon: Icon(Icons.public),
            label: 'マップ',
          ),
        ],
      ),
    );
  }
}
