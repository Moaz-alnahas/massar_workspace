import 'package:flutter/material.dart';
import 'package:massar/app/presentation/home_screen/view/home_screen.dart';
import 'package:massar/app/presentation/login_screen/view/login_screen.dart';
import 'package:massar/app/presentation/splash_screen/splash_screen.dart';
import 'package:massar/app/route/app_routes.dart';

final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

class RouteGenerator {
  static Route<dynamic> getRoute(
    RouteSettings settings,
  ) {
    switch (settings.name) {
      case Routes.splashRoute:
        return MaterialPageRoute(builder: (_) => const SplashScreen());
      case Routes.homeRoute:
        return MaterialPageRoute(builder: (_) => const HomeScreen());
      case Routes.loginRoute:
        return MaterialPageRoute(builder: (_) => const LoginScreen());
      default:
        // change it to home screen
        return MaterialPageRoute(builder: (_) => SplashScreen());
    }
  }
}
