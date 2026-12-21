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
import 'package:massar/app/core/widget/gold_chip.dart';
import 'package:massar/app/core/widget/offer_banner.dart';
import 'package:massar/app/screens/home/bloc/home_page_bloc.dart';
import 'package:massar/app/screens/home/bloc/home_page_event.dart';
import 'package:massar/app/screens/home/core/home_page_repo.dart';
import 'package:massar/app/screens/home/core/home_page_service.dart';
import 'package:massar/app/screens/home/view/home_page.dart';

import 'helpers/app_test_helpers.dart';

class _FakeOfferRepository extends OfferRepository {
  _FakeOfferRepository() : super(service: OfferService(DioService(Dio())));

  Future<List<Place>> Function(String type) onTopRated =
      (_) async => [_restaurant];
  Completer<void>? gate;
  List<OfferData> offers = const [];

  @override
  Future<List<OfferData>> getOffers() async {
    await gate?.future;
    return offers;
  }

  @override
  Future<List<ProvinceData>> getProvinces() async => [
        for (final (i, name) in ['Damascus', 'Aleppo', 'Homs', 'Hama'].indexed)
          ProvinceData.fromJson({'id': i + 1, 'name': name}),
      ];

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

void main() {
  late _FakeOfferRepository repo;

  setUpAll(loadAppFonts);

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    await locator.reset();
    repo = _FakeOfferRepository();
  });

  group('HomePageBloc', () {
    test('loads the top rated restaurants with the rest',
        () async {
      final bloc = HomePageBloc(offerRepository: repo)
        ..add(const LoadOffersEvent());
      await bloc.stream.firstWhere((s) => s.status == NetworkStatus.success);
      expect(bloc.state.topRestaurants.single.id, 1);
      await bloc.close();
    });

    test('a failing top-rated request does not break Home', () async {
      repo.onTopRated = (_) async => throw Exception('500');
      final bloc = HomePageBloc(offerRepository: repo)
        ..add(const LoadOffersEvent());
      await bloc.stream.firstWhere((s) => !s.status.isInProgress);
      expect(bloc.state.status, NetworkStatus.success);
      expect(bloc.state.topRestaurants, isEmpty);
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

    testWidgets('governorates three in a row, the capital gold, no search box',
        (tester) async {
      await pump(tester);
      await settle(tester);

      Finder chip(int id) => find.byKey(ValueKey('province_$id'));
      final top = tester.getTopLeft(chip(1)).dy;
      expect(tester.getTopLeft(chip(3)).dy, top);
      expect(tester.getTopLeft(chip(4)).dy, greaterThan(top));
      expect(tester.widget<GoldChip>(chip(1)).selected, isTrue);
      expect(tester.widget<GoldChip>(chip(2)).selected, isFalse);
      expect(find.byType(TextField), findsNothing);
      expect(find.textContaining('otel'), findsNothing);
    });

    testWidgets('offers are banners, followed by "advertise here"',
        (tester) async {
      repo.offers = [
        OfferData.fromJson({'id': 1, 'title': '15% off lunch', 'discount': 15}),
      ];
      await pump(tester);
      await settle(tester);
      expect(find.text('15% off lunch'), findsOneWidget);
      await tester.drag(find.byType(PageView), const Offset(-300, 0));
      await settle(tester);
      expect(find.byType(AdvertiseBanner), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the bell says there is nothing yet', (tester) async {
      await pump(tester);
      await settle(tester);
      await tester.tap(find.byTooltip('Notifications'));
      await settle(tester);
      expect(find.text('No notifications yet.'), findsOneWidget);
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

      await tester.scrollUntilVisible(find.text('Who we are'), 300,
          scrollable: list);
      expect(find.byKey(const ValueKey('social_facebook')), findsOneWidget);
      expect(find.byKey(const ValueKey('social_whatsapp')), findsOneWidget);
      expect(find.byKey(const ValueKey('social_instagram')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('sections with no places are hidden', (tester) async {
      repo.onTopRated = (_) async => const [];
      await pump(tester);
      await settle(tester);
      expect(find.text('Top rated restaurants'), findsNothing);
    });
  });
}
