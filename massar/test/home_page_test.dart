import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:massar/app/core/bloc/app_bloc.dart';
import 'package:massar/app/core/di.dart';
import 'package:massar/app/core/model/models.dart';
import 'package:massar/app/core/network/dio_service.dart';
import 'package:massar/app/core/network/network_status.dart';
import 'package:massar/app/core/resource/sizer_utils.dart';
import 'package:massar/app/core/resource/theme_manager.dart';
import 'package:massar/app/core/widget/app_skeleton.dart';
import 'package:massar/app/screens/home/bloc/home_page_bloc.dart';
import 'package:massar/app/screens/home/bloc/home_page_event.dart';
import 'package:massar/app/screens/home/core/home_page_repo.dart';
import 'package:massar/app/screens/home/core/home_page_service.dart';
import 'package:massar/app/screens/home/view/home_page.dart';

import 'helpers/app_test_helpers.dart';

class _FakeOfferRepository extends OfferRepository {
  _FakeOfferRepository() : super(service: OfferService(DioService(Dio())));

  Future<List<Place>> Function(String type) onTopRated =
      (type) async => type == 'hotel' ? [_hotel] : [_restaurant];
  Completer<void>? gate;

  @override
  Future<List<OfferData>> getOffers() async {
    await gate?.future;
    return const [];
  }

  @override
  Future<List<ProvinceData>> getProvinces() async => const [];

  @override
  Future<List<Place>> getTopRated(String type) => onTopRated(type);
}

final _restaurant = Place.fromJson({
  'id': 1,
  'name': 'مطعم نارنج',
  'name_en': 'Naranj',
  'type': 'restaurant',
  'description': '',
  'rating_avg': 4.5,
  'ratings_count': 12,
  'province_name': 'Damascus',
});

final _hotel = Place.fromJson({
  'id': 2,
  'name': 'Beit Al Mamlouka',
  'type': 'hotel',
  'description': '',
  'rating_avg': 5,
  'ratings_count': 1,
});

void main() {
  late _FakeOfferRepository repo;

  setUpAll(loadAppFonts);

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    await locator.reset();
    repo = _FakeOfferRepository();
  });

  group('HomePageBloc', () {
    test('loads the top rated restaurants and hotels with the rest',
        () async {
      final bloc = HomePageBloc(offerRepository: repo)
        ..add(const LoadOffersEvent());
      await bloc.stream.firstWhere((s) => s.status == NetworkStatus.success);
      expect(bloc.state.topRestaurants.single.id, 1);
      expect(bloc.state.topHotels.single.id, 2);
      await bloc.close();
    });

    test('a failing top-rated request does not break Home', () async {
      repo.onTopRated = (_) async => throw Exception('500');
      final bloc = HomePageBloc(offerRepository: repo)
        ..add(const LoadOffersEvent());
      await bloc.stream.firstWhere((s) => !s.status.isInProgress);
      expect(bloc.state.status, NetworkStatus.success);
      expect(bloc.state.topRestaurants, isEmpty);
      expect(bloc.state.topHotels, isEmpty);
      await bloc.close();
    });
  });

  group('Home tab', () {
    Future<void> pump(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final appBloc = AppBloc(FakeAuthRepository());
      final home = HomePageBloc(offerRepository: repo)
        ..add(const LoadOffersEvent());
      addTearDown(appBloc.close);
      addTearDown(home.close);

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<AppBloc>.value(value: appBloc),
            BlocProvider<HomePageBloc>.value(value: home),
          ],
          child: Sizer(
            builder: (_, __, ___) => MaterialApp(
              theme: getApplicationTheme(brightness: Brightness.dark),
              home: const HomePage(),
            ),
          ),
        ),
      );
    }

    Future<void> settle(WidgetTester tester) async {
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    testWidgets('shows a skeleton while loading', (tester) async {
      repo.gate = Completer<void>();
      await pump(tester);
      await tester.pump();
      expect(find.byType(AppSkeleton), findsOneWidget);
      repo.gate!.complete();
      await settle(tester);
      expect(find.byType(AppSkeleton), findsNothing);
    });

    testWidgets('top rated sections, Who we are and the social buttons',
        (tester) async {
      await pump(tester);
      await settle(tester);

      final list = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(find.text('Top rated restaurants'), 300,
          scrollable: list);
      expect(find.text('Naranj'), findsOneWidget, reason: 'English name');
      expect(find.text('12 ratings'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('Top rated hotels'), 300,
          scrollable: list);
      expect(find.text('Beit Al Mamlouka'), findsOneWidget);
      expect(find.text('1 rating'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('Who we are'), 300,
          scrollable: list);
      expect(find.byKey(const ValueKey('social_facebook')), findsOneWidget);
      expect(find.byKey(const ValueKey('social_whatsapp')), findsOneWidget);
      expect(find.byKey(const ValueKey('social_instagram')), findsOneWidget);
      expect(find.textContaining('OpenStreetMap'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('sections with no places are hidden', (tester) async {
      repo.onTopRated = (_) async => const [];
      await pump(tester);
      await settle(tester);
      expect(find.text('Top rated restaurants'), findsNothing);
      expect(find.text('Top rated hotels'), findsNothing);
    });
  });
}
