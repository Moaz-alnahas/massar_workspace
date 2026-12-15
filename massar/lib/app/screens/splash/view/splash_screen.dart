import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:massar/app/core/bloc/app_bloc.dart';
import 'package:massar/app/core/bloc/app_state.dart';
import 'package:massar/app/core/route/app_routes.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocListener<AppBloc, AppState>(
      listener: (context, state) {
        if (state is IsLoggedIn || state is IsNotLoggedIn) {
          Navigator.pushNamedAndRemoveUntil(
            context,
            Routes.homeRoute,
            (route) => false,
          );
        }
      },
      child: SizedBox(
        child: Image.asset(
          "assets/images/logo.png",
          width: 120,
          height: 120,
        ),
      ),
    );
  }
}
