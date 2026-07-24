import 'package:flutter/material.dart';
import 'package:massar/app/presentation/login_screen/view/login_screen.dart';
import 'package:massar/app/widget/curtain_slide_route.dart';

class LoginBtn extends StatelessWidget {
  const LoginBtn({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialButton(
      color: Colors.black,
      onPressed: () {
        Navigator.of(context).push(
          CurtainSlideRoute(page: const LoginScreen()),
        );
      },
      child: const Text(
        "Login",
        style: TextStyle(color: Colors.white),
      ),
    );
  }
}
