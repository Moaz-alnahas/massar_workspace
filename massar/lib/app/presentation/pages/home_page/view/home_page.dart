import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:massar/app/core/bloc/app_bloc.dart';
import 'package:massar/app/core/bloc/app_event.dart';
import 'package:massar/app/core/bloc/app_state.dart';
import 'package:massar/app/core/di.dart';
import 'package:massar/app/core/resource/color_manager.dart';
import 'package:massar/app/core/resource/sizer_utils.dart';
import 'package:massar/app/presentation/pages/home_page/bloc/home_page_bloc.dart';
import 'package:massar/app/presentation/pages/home_page/bloc/home_page_event.dart';
import 'package:massar/app/presentation/pages/home_page/bloc/home_page_state.dart';
import 'package:massar/app/widget/login_btn.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<HomePageBloc>(
      create: (context) => locator<HomePageBloc>()
        ..add(
          LoadOffersEvent(),
        ),
      child: Scaffold(
        appBar: AppBar(
          title: const Text("Massar"),
          actions: [
            BlocBuilder<AppBloc, AppState>(
              builder: (context, state) {
                if (state is IsLoggedIn) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: GestureDetector(
                      onTap: () {
                        context.read<AppBloc>().add(LogoutRequested());
                      },
                      child: const CircleAvatar(
                        backgroundImage: NetworkImage(
                          "https://i.pravatar.cc/150?img=3",
                        ),
                      ),
                    ),
                  );
                }

                return Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: LoginBtn(),
                );
              },
            ),
          ],
        ),
        body: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: 20.h),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 20.h),
                child: Text(
                  "Offers",
                  style: TextStyle(fontSize: 20.h, fontWeight: FontWeight.w500),
                ),
              ),
              SizedBox(height: 10.h),

              // ================= Offers List =================
              SizedBox(
                height: 250.h,
                child: BlocBuilder<HomePageBloc, HomePageState>(
                  builder: (context, state) {
                    if (state is HomePageLoading) {
                      return const Center(child: CircularProgressIndicator());
                    } else if (state is HomePageLoaded) {
                      final offers = state.offers;

                      if (offers.isEmpty) {
                        return const Center(child: Text("No offers available"));
                      }
                      return ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: offers.length,
                        itemBuilder: (context, index) {
                          final offer = offers[index];
                          print(offer.image);
                          return Container(
                            width: 200.h,
                            margin: EdgeInsets.only(left: 20.h),
                            decoration: BoxDecoration(
                              color: ColorManager.white,
                              borderRadius: BorderRadius.circular(20.h),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.grey.withOpacity(0.3),
                                  blurRadius: 5,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Offer Image
                                ClipRRect(
                                  borderRadius: BorderRadius.vertical(
                                      top: Radius.circular(20.h)),
                                  child: Image.network(
                                    offer.image,
                                    height: 120.h,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                Padding(
                                  padding: EdgeInsets.all(10.h),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        offer.title,
                                        style: TextStyle(
                                          fontSize: 16.h,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      SizedBox(height: 5.h),
                                      Text(
                                        offer.description,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(fontSize: 12.h),
                                      ),
                                      SizedBox(height: 5.h),
                                      Text(
                                        "Price: \$${offer.price}",
                                        style: TextStyle(
                                          fontSize: 14.h,
                                          fontWeight: FontWeight.w500,
                                          color: ColorManager.accent,
                                        ),
                                      ),
                                      Text(
                                        "Discount: ${offer.discount}%",
                                        style: TextStyle(
                                          fontSize: 14.h,
                                          fontWeight: FontWeight.w500,
                                          color: Colors.green,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      );
                    } else if (state is HomePageError) {
                      return Center(child: Text(state.message));
                    }

                    return const SizedBox.shrink();
                  },
                ),
              ),
              SizedBox(height: 20.h),
            ],
          ),
        ),
      ),
    );
  }
}
