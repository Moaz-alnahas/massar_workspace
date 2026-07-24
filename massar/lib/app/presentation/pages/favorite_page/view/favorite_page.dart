import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:massar/app/core/bloc/app_bloc.dart';
import 'package:massar/app/core/bloc/app_state.dart';
import 'package:massar/app/core/resource/sizer_utils.dart';
import 'package:massar/app/widget/login_btn.dart';

class FavoritePage extends StatelessWidget {
  const FavoritePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: BlocBuilder<AppBloc, AppState>(
          builder: (context, state) {
            if (state is IsLoggedIn) {
              return Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text("You need to add favorite"),
                ],
              );
            }
            return Column(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 10.h,
              children: [
                Text("please Login to add Favorite"),
                LoginBtn(),
              ],
            );
          },
        ),
      ),
    );
  }
}
