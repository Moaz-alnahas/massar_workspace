import 'package:flutter/material.dart';
import 'package:massar/app/core/l10n/app_strings.dart';
import 'package:massar/app/core/resource/app_colors.dart';
import 'package:massar/app/screens/favorites/view/favorite_page.dart';
import 'package:massar/app/screens/home/view/home_page.dart';
import 'package:massar/app/screens/map/view/map_page.dart';
import 'package:massar/app/screens/profile/view/profile_page.dart';
import 'package:massar/app/screens/search/view/search_page.dart';

/// The app after the splash: five tabs with a bottom bar.
///
/// Any screen inside can switch tab with `MainScreen.of(context)?.selectTab`.
class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  static const int profileTab = 0;
  static const int favoritesTab = 1;
  static const int homeTab = 2;
  static const int searchTab = 3;
  static const int mapTab = 4;

  static MainScreenState? of(BuildContext context) =>
      context.findAncestorStateOfType<MainScreenState>();

  @override
  State<MainScreen> createState() => MainScreenState();
}

class MainScreenState extends State<MainScreen> {
  int _currentIndex = MainScreen.homeTab;

  static const List<Widget> _pages = [
    ProfilePage(),
    FavoritePage(),
    HomePage(),
    SearchPage(),
    MapPage(),
  ];

  void selectTab(int index) {
    if (index == _currentIndex) return;
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final s = context.s;

    final items = <(IconData, IconData, String)>[
      (Icons.person_outline_rounded, Icons.person_rounded, s.navProfile),
      (Icons.favorite_border_rounded, Icons.favorite_rounded, s.navFavorite),
      (Icons.home_outlined, Icons.home_rounded, s.navHome),
      (Icons.search_rounded, Icons.search_rounded, s.navSearch),
      (Icons.map_outlined, Icons.map_rounded, s.navMap),
    ];

    return Scaffold(
      body: _pages[_currentIndex],
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: colors.divider)),
        ),
        child: BottomNavigationBar(
          backgroundColor: colors.navBar,
          type: BottomNavigationBarType.fixed,
          currentIndex: _currentIndex,
          onTap: selectTab,
          items: [
            for (final (icon, activeIcon, label) in items)
              BottomNavigationBarItem(
                label: label,
                tooltip: label,
                icon: Icon(icon, size: 24),
                activeIcon: Icon(activeIcon, size: 26),
              ),
          ],
        ),
      ),
    );
  }
}
