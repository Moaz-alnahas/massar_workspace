import 'package:flutter/material.dart';
import 'package:massar/app/screens/main/view/main_screen.dart';
import 'package:massar/app/screens/login/view/login_screen.dart';
import 'package:massar/app/screens/city/view/cities_page.dart';
import 'package:massar/app/screens/splash/view/splash_screen.dart';
import 'package:massar/app/core/route/app_routes.dart';

final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

class RouteGenerator {
  static Route<dynamic> getRoute(
    RouteSettings settings,
  ) {
    switch (settings.name) {
      case Routes.splashRoute:
        return MaterialPageRoute(builder: (_) => const SplashScreen());
      case Routes.homeRoute:
        return MaterialPageRoute(builder: (_) => const MainScreen());
      case Routes.loginRoute:
        return MaterialPageRoute(builder: (_) => const LoginScreen());
      case Routes.citiesRoute:
        final int id = settings.arguments as int;

        return MaterialPageRoute(
          builder: (_) => CitiesScreen(
            id: id,
          ),
        );
      default:
        // change it to home screen
        return MaterialPageRoute(builder: (_) => SplashScreen());
    }
  }
}
