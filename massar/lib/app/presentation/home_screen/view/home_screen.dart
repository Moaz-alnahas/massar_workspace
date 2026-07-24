import 'package:flutter/material.dart';
import 'package:massar/app/presentation/pages/favorite_page/view/favorite_page.dart';
import 'package:massar/app/presentation/pages/home_page/view/home_page.dart';
import 'package:massar/app/presentation/pages/map_page/view/map_page.dart';
import 'package:massar/app/presentation/pages/profile_page/view/profile_page.dart';
import 'package:massar/app/presentation/pages/search_page/view/search_page.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 2;

  final List<Widget> _pages = const [
    ProfilePage(),
    FavoritePage(),
    HomePage(),
    SearchPage(),
    MapPage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        items: List.generate(5, (index) {
          final icons = [
            Icons.person,
            Icons.favorite,
            Icons.home,
            Icons.search,
            Icons.map_rounded,
          ];

          final labels = [
            "Profile",
            "Favorite",
            "Home",
            "Search",
            "Map",
          ];

          final isSelected = _currentIndex == index;

          return BottomNavigationBarItem(
            label: labels[index],
            icon: AnimatedScale(
              scale: isSelected ? 1.3 : 1.0,
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              child: Icon(
                icons[index],
                size: 25,
              ),
            ),
          );
        }),
      ),
    );
  }
}
