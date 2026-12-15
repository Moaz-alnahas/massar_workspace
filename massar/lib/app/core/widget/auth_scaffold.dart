import 'package:flutter/material.dart';
import 'package:massar/app/core/resource/app_spacing.dart';
import 'package:massar/app/core/resource/app_colors.dart';
import 'package:massar/app/core/resource/sizer_utils.dart';

/// The layout shared by the login, sign-up and verification screens: a dark
/// header with a back arrow and a title, and a light rounded body below.
class AuthScaffold extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const AuthScaffold({
    super.key,
    required this.title,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Scaffold(
      backgroundColor: colors.screen,
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Container(
              width: double.infinity,
              height: 200.h,
              padding: EdgeInsetsDirectional.only(
                top: 50.h,
                start: AppSpacing.xxl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  InkWell(
                    onTap: () => Navigator.pop(context),
                    child: Icon(
                      Icons.arrow_back_ios_new_outlined,
                      color: colors.onScreen,
                      size: 20.h,
                    ),
                  ),
                  SizedBox(height: 60.h),
                  // One line, shrunk to fit: the header has a fixed height and
                  // some titles (e.g. in Arabic) are longer than the screen.
                  Padding(
                    padding: EdgeInsetsDirectional.only(end: AppSpacing.xxl),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        title,
                        maxLines: 1,
                        style: TextStyle(
                          color: colors.onScreen,
                          fontSize: 34.h,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Container(
                width: double.infinity,
                padding: EdgeInsets.only(
                  left: AppSpacing.lg,
                  top: 40.h,
                  right: AppSpacing.lg,
                ),
                decoration: BoxDecoration(
                  color: colors.sheet,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(30),
                    topRight: Radius.circular(30),
                  ),
                ),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: children,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
