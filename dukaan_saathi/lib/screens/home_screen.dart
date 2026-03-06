import 'package:flutter/material.dart';

import 'add_product_screen.dart';
import 'chat_screen.dart';
import 'inventory_screen.dart';
import 'sell_inventory_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0;

  static const _pages = <Widget>[
    ChatScreen(),
    InventoryScreen(),
    AddProductScreen(),
    SellInventoryScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (value) {
          setState(() => _index = value);
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.chat_bubble_outline), label: 'Chat'),
          NavigationDestination(icon: Icon(Icons.inventory_2_outlined), label: 'Inventory'),
          NavigationDestination(icon: Icon(Icons.add_box_outlined), label: 'Add'),
          NavigationDestination(icon: Icon(Icons.point_of_sale_outlined), label: 'Sell'),
        ],
      ),
    );
  }
}
