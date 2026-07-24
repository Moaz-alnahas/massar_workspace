import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:massar/app/core/auth/auth_repository.dart';
import 'package:massar/app/core/bloc/app_bloc.dart';
import 'package:massar/app/core/bloc/app_event.dart';
import 'package:massar/app/core/di.dart';
import 'package:massar/app/core/resource/color_manager.dart';
import 'package:massar/app/core/resource/sizer_utils.dart';
import 'package:massar/app/presentation/login_screen/widget/login_widget.dart';
import 'package:massar/app/core/secure_storage/secure_storage.dart';
import 'package:massar/app/widget/custom_btn.dart';
import 'package:massar/app/widget/custom_text_input.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submitLogin() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      setState(() => _errorMessage = "Please enter email and password");
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final (token, user) =
          await locator<AuthRepository>().login(email, password);

      await secureStorage.setToken(token);
      await secureStorage.setUser(jsonEncode(user.toJson()));
      await secureStorage.setLoggedIn(true);

      if (!mounted) return;
      context.read<AppBloc>().add(LoginRequested());
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromRGBO(29, 29, 29, 1),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Container(
              width: double.infinity,
              height: 200.h,
              padding: EdgeInsets.only(top: 50.h, left: 30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  InkWell(
                    onTap: () => Navigator.pop(context),
                    child: Icon(
                      Icons.arrow_back_ios_new_outlined,
                      color: Colors.white,
                      size: 20.h,
                    ),
                  ),
                  SizedBox(height: 60.h),
                  Text(
                    "Login to Massar",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 34.h,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Container(
                width: double.infinity,
                padding: EdgeInsets.only(left: 20.h, top: 40.h, right: 20.h),
                decoration: const BoxDecoration(
                  color: Color.fromARGB(255, 245, 245, 245),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(30),
                    topRight: Radius.circular(30),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CustomTextInput(
                      textDirection: TextDirection.ltr,
                      hint: "email",
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                    ),
                    SizedBox(height: 15.h),
                    CustomTextInput(
                      textDirection: TextDirection.ltr,
                      hint: "password",
                      controller: _passwordController,
                      isPassword: true,
                    ),
                    if (_errorMessage != null) ...[
                      SizedBox(height: 10.h),
                      Text(
                        _errorMessage!,
                        style: const TextStyle(
                          color: Colors.red,
                          fontSize: 13,
                        ),
                      ),
                    ],
                    SizedBox(height: 30.h),
                    CustomButton(
                      widget: Text(
                        "Login",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      height: 60.h,
                      borderRadius: 16.h,
                      isLoading: _isLoading,
                      onPressed: _submitLogin,
                    ),
                    SizedBox(height: 30.h),
                    Container(
                      width: double.infinity,
                      height: 1.5.h,
                      decoration: BoxDecoration(
                        color: const Color.fromRGBO(29, 29, 29, 1),
                        borderRadius: BorderRadius.circular(18.h),
                      ),
                    ),
                    SizedBox(height: 30.h),
                    CustomButton(
                      backgroundColor: ColorManager.white,
                      widget: loginGoogle(context),
                      onPressed: () {},
                    ),
                    SizedBox(height: 20.h),
                    CustomButton(
                      widget: loginFacebook(context),
                      onPressed: () {},
                      backgroundColor: const Color.fromARGB(255, 8, 122, 215),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
