import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:massar/app/core/bloc/app_bloc.dart';
import 'package:massar/app/core/bloc/app_event.dart';
import 'package:massar/app/core/bloc/app_state.dart';
import 'package:massar/app/core/resource/color_manager.dart';
import 'package:massar/app/core/resource/sizer_utils.dart';
import 'package:massar/app/widget/login_btn.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    List<Map> menu = [
      {
        "title": "Edit Profile",
        "icon": Icons.edit,
        "press": () {
          print("edit");
        },
      },
      {
        "title": "Change Language",
        "icon": Icons.language,
        "press": () {
          print("lang");
        },
      },
      {
        "title": "Change Password",
        "icon": Icons.password,
        "press": () {
          print("password");
        },
      },
      {
        "title": "About",
        "icon": Icons.announcement_rounded,
        "press": () {
          print("about");
        },
      },
    ];

    return Scaffold(
      body: Center(
        child: BlocBuilder<AppBloc, AppState>(
          builder: (context, state) {
            if (state is IsLoggedIn) {
              return Column(
                children: [
                  Container(
                    width: double.infinity,
                    height: 300.h,
                    decoration: BoxDecoration(
                      color: ColorManager.black,
                      borderRadius: BorderRadius.only(
                        bottomLeft: Radius.circular(30.h),
                        bottomRight: Radius.circular(30.h),
                      ),
                    ),
                    child: SafeArea(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const CircleAvatar(
                            radius: 50,
                            backgroundImage: NetworkImage(
                              "https://i.pravatar.cc/150?img=3",
                            ),
                          ),
                          SizedBox(height: 30.h),
                          Text(
                            "Your name here",
                            style: TextStyle(
                                color: ColorManager.white, fontSize: 20.h),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(8.0),
                      margin:
                          EdgeInsets.only(top: 10.h, left: 10.h, right: 10.h),
                      child: Column(
                        spacing: 10.h,
                        children: List.generate(
                          menu.length,
                          (index) => GestureDetector(
                            onTap: menu[index]["press"],
                            child: Container(
                              padding: EdgeInsets.all(10),
                              height: 55.h,
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    spacing: 20.h,
                                    children: [
                                      Icon(
                                        menu[index]["icon"],
                                        color: ColorManager.grey,
                                      ),
                                      Text(menu[index]["title"]),
                                    ],
                                  ),
                                  Icon(
                                    Icons.arrow_forward_ios_rounded,
                                    color: ColorManager.grey,
                                    size: 18.h,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => context.read<AppBloc>().add(LogoutRequested()),
                    child: Text("LogOut"),
                  ),
                ],
              );
            }
            // بدون تسجيل دخول

            return Column(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 10.h,
              children: [
                Text("please Login to Display profile"),
                LoginBtn(),
              ],
            );
          },
        ),
      ),
    );
  }
}
