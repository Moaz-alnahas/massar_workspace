import 'package:flutter/material.dart';

class CurtainSlideRoute extends PageRouteBuilder {
  final Widget page;

  CurtainSlideRoute({required this.page})
      : super(
          transitionDuration: const Duration(milliseconds: 400),
          reverseTransitionDuration: const Duration(milliseconds: 400),
          pageBuilder: (_, __, ___) => page,
          transitionsBuilder: (_, animation, __, child) {
            final offset = Tween(
              begin: const Offset(1, 0),
              end: Offset.zero,
            ).animate(CurvedAnimation(
              parent: animation,
              curve: Curves.easeInOutCubic,
            ));

            return SlideTransition(
              position: offset,
              child: child,
            );
          },
        );
}
