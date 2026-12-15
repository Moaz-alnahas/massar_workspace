import 'package:flutter/material.dart';
import 'package:massar/app/core/l10n/app_strings.dart';
import 'package:massar/app/core/resource/app_colors.dart';
import 'package:massar/app/screens/login/view/login_screen.dart';
import 'package:massar/app/core/widget/curtain_slide_route.dart';

class LoginBtn extends StatelessWidget {
  const LoginBtn({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return MaterialButton(
      color: colors.button,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      onPressed: () {
        Navigator.of(context).push(
          CurtainSlideRoute(page: LoginScreen()),
        );
      },
      child: Text(
        context.s.login,
        style: TextStyle(color: colors.onButton),
      ),
    );
  }
}
