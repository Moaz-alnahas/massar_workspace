import 'package:flutter/material.dart';
import 'package:massar/app/core/resource/sizer_utils.dart';

class OffersScreen extends StatelessWidget {
  const OffersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    List color = [
      const Color.fromARGB(255, 251, 219, 123),
      const Color.fromARGB(255, 173, 214, 248),
      const Color.fromARGB(255, 173, 246, 176),
      const Color.fromARGB(255, 243, 176, 171),
    ];
    return SizedBox(
      height: 200.h,
      child: ListView.builder(
        itemCount: color.length,
        shrinkWrap: true,
        physics: AlwaysScrollableScrollPhysics(),
        scrollDirection: Axis.horizontal,
        itemBuilder: (context, index) => Container(
          width: 200.h,
          margin: EdgeInsets.only(
            left: 20.h,
          ),
          decoration: BoxDecoration(
            color: color[index],
            borderRadius: BorderRadius.circular(30.h),
          ),
        ),
      ),
    );
  }
}
