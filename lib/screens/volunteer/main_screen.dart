import 'package:flutter/material.dart';

import 'package:pawtime/widgets/paw_bottom_nav.dart';
import 'package:pawtime/screens/volunteer/favorites_screen.dart';
import 'package:pawtime/screens/volunteer/home_screen.dart';
import 'package:pawtime/screens/volunteer/my_walks_screen.dart';
import 'package:pawtime/screens/volunteer/profile_screen.dart';

// Favorites and bookings now live in BLoCs, so MainScreen only switches tabs.
class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _index = 0;

  static const _pages = [
    HomeScreen(),
    MyWalksScreen(),
    FavoritesScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _index, children: _pages),
      bottomNavigationBar: PawBottomNav(
        currentIndex: _index,
        onTap: (i) => setState(() => _index = i),
      ),
    );
  }
}
