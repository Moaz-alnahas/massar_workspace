import 'package:flutter/material.dart';
import 'package:massar/app/core/resource/color_manager.dart';
import 'package:massar/app/core/resource/font_manager.dart';
import 'package:massar/app/core/resource/styles_manager.dart';

ThemeData getApplicationTheme() {
  return ThemeData(
    // main colors
    colorScheme: ColorScheme.light(
      primary: Colors.black,
      secondary: Colors.black,
      surface: Colors.white,
      background: Colors.white,
    ),
    primaryColor: ColorManager.primary,
    primaryColorLight: ColorManager.primary,
    primaryColorDark: ColorManager.darkPrimary,
    disabledColor: ColorManager.grey,
    splashColor: Colors.transparent,
    fontFamily: FontConstants.fontFamily,
    cardTheme: CardTheme(
      color: Colors.transparent,
      shadowColor: ColorManager.grey,
      // elevation: AppSize.s4),
    ),
    // app bar theme
    appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        // shadowColor: ColorManager.secondary,
        titleTextStyle:
            getRegularStyle(fontSize: FontSize.s30, color: ColorManager.black)),
    // button theme
    buttonTheme: ButtonThemeData(
        shape: const StadiumBorder(),
        disabledColor: ColorManager.grey,
        buttonColor: ColorManager.black,
        highlightColor: Colors.transparent,
        hoverColor: Colors.transparent,
        splashColor: Colors.transparent),

    // elevated button them
    elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
            textStyle: getRegularStyle(
                color: ColorManager.white, fontSize: FontSize.s17),
            backgroundColor: ColorManager.black,
            shape: RoundedRectangleBorder(
                // borderRadius: BorderRadius.circular(AppSize.s12),
                ))),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: Colors.black.withOpacity(0),
    ),
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      backgroundColor: Colors.white,
      elevation: 0,
      type: BottomNavigationBarType.fixed,
      selectedItemColor: ColorManager.black,
      unselectedItemColor: ColorManager.grey,
      showSelectedLabels: false,
      showUnselectedLabels: false,
    ),

    // input decoration theme (text form field)
    //   inputDecorationTheme: InputDecorationTheme(
    //       filled: true,
    //       fillColor: ColorManager.input,
    //       // content padding
    //       // contentPadding: const EdgeInsets.all(AppPadding.p8),
    //       // hint style
    //       hintStyle:
    //           getRegularStyle(color: ColorManager.grey, fontSize: FontSize.s17),
    //       labelStyle: getMediumStyle(
    //           color: ColorManager.lightGrey, fontSize: FontSize.s17),
    //       errorStyle:
    //           getRegularStyle(color: ColorManager.error, fontSize: FontSize.s12),

    //       // enabled border style
    //       enabledBorder: const OutlineInputBorder(
    //           borderSide:
    //               BorderSide(color: Colors.transparent, width: AppSize.s1_5),
    //           borderRadius: BorderRadius.all(Radius.circular(AppSize.s8))),

    //       // // focused border style
    //       focusedBorder: const OutlineInputBorder(
    //           borderSide:
    //               BorderSide(color: Colors.transparent, width: AppSize.s1_5),
    //           borderRadius: BorderRadius.all(Radius.circular(AppSize.s8))),

    //       // // error border style
    //       errorBorder: OutlineInputBorder(
    //           borderSide:
    //               BorderSide(color: ColorManager.error, width: AppSize.s1_5),
    //           borderRadius: const BorderRadius.all(Radius.circular(AppSize.s8))),
    //       // // focused border style
    //       focusedErrorBorder: OutlineInputBorder(
    //           borderSide:
    //               BorderSide(color: ColorManager.error, width: AppSize.s1_5),
    //           borderRadius: const BorderRadius.all(Radius.circular(AppSize.s8)))),
    //   // label style
  );
}
