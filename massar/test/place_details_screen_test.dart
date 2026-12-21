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
import 'package:massar/app/core/resource/sizer_utils.dart';
import 'package:massar/app/core/resource/theme_manager.dart';
import 'package:massar/app/screens/place_details/bloc/place_details_bloc.dart';
import 'package:massar/app/screens/place_details/core/place_details_repository.dart';
import 'package:massar/app/screens/place_details/core/place_details_service.dart';
import 'package:massar/app/screens/place_details/view/place_details_screen.dart';
import 'package:massar/app/screens/place_rating/bloc/place_rating_bloc.dart';

import 'helpers/app_test_helpers.dart';
import 'helpers/rating_fakes.dart';

class _FakePlaceRepository extends PlaceDetailsRepository {
  _FakePlaceRepository()
      : super(service: PlaceDetailsService(DioService(Dio())));

  Future<Place?> Function(int id) onGet = (_) async => null;

  @override
  Future<Place?> getPlace(int id) => onGet(id);
}

Place _restaurant({String? phone = '+963 11 222 3333'}) => Place.fromJson({
      'id': 3,
      'name': 'Naranj',
      'type': 'restaurant',
      'description': 'Syrian food in the old city.',
      'phone': phone,
      'min_price': '10.00',
      'max_price': '40.00',
      'opening_time': '09:00',
      'closing_time': '23:00',
      'rating': 4.5,
      'offers': [
        {'id': 1, 'title': 'Breakfast', 'discount': 10, 'price': 20},
        {'id': 2, 'title': 'Family dinner', 'discount': 25, 'price': 80},
      ],
    });

void main() {
  late _FakePlaceRepository repo;

  setUpAll(loadAppFonts);

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    await locator.reset();
    repo = _FakePlaceRepository();
    locator.registerFactoryParam<PlaceDetailsBloc, int, void>(
      (id, _) => PlaceDetailsBloc(repository: repo, placeId: id),
    );
    locator.registerFactoryParam<PlaceRatingBloc, int, void>(
      (id, _) => PlaceRatingBloc(
          repository: FakeRatingRepository(), placeId: id),
    );
  });

  tearDown(() => locator.reset());

  Future<void> pump(WidgetTester tester, Widget screen,
      {Brightness brightness = Brightness.dark}) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final appBloc = AppBloc(FakeAuthRepository());
    addTearDown(appBloc.close);

    await tester.pumpWidget(
      BlocProvider<AppBloc>.value(
        value: appBloc,
        child: Sizer(
          builder: (_, __, ___) => MaterialApp(
            theme: getApplicationTheme(brightness: brightness),
            home: screen,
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

  testWidgets('loads the place, shows its offers with the discount and Call',
      (tester) async {
    repo.onGet = (_) async => _restaurant();

    await pump(tester, const PlaceDetailsScreen(placeId: 3));
    await settle(tester);

    expect(find.text('Naranj'), findsOneWidget);
    expect(find.text('Offers at this place'), findsOneWidget);
    expect(find.text('10% OFF'), findsOneWidget);
    expect(find.text('25% OFF'), findsOneWidget);
    expect(find.text(r'$60'), findsOneWidget, reason: '80 with 25% off');
    expect(find.text(r'You save $20'), findsOneWidget);
    expect(find.text('Call the restaurant'), findsOneWidget);
    expect(find.text('Call to book a table or ask about an offer.'),
        findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the offer the user tapped comes first and is marked',
      (tester) async {
    repo.onGet = (_) async => _restaurant();

    await pump(
      tester,
      const PlaceDetailsScreen(placeId: 3, highlightOfferId: 2),
      brightness: Brightness.light,
    );
    await settle(tester);

    expect(find.text('The offer you opened'), findsOneWidget);
    final family = tester.getTopLeft(find.text('Family dinner')).dy;
    final breakfast = tester.getTopLeft(find.text('Breakfast')).dy;
    expect(family, lessThan(breakfast));
    expect(tester.takeException(), isNull);
  });

  testWidgets('without a phone number there is no Call button, only Directions',
      (tester) async {
    repo.onGet = (_) async => _restaurant(phone: null);

    await pump(tester, const PlaceDetailsScreen(placeId: 3));
    await settle(tester);

    expect(find.text('Call the restaurant'), findsNothing);
    expect(find.text('Directions'), findsOneWidget);
    expect(find.text('Opens Google Maps to search for this place.'),
        findsOneWidget,
        reason: 'no location yet, so Directions searches Google Maps');
    expect(tester.takeException(), isNull);
  });

  testWidgets('a blank phone number is treated as none', (tester) async {
    repo.onGet = (_) async => _restaurant(phone: '   ');

    await pump(tester, const PlaceDetailsScreen(placeId: 3));
    await settle(tester);

    expect(find.text('Call the restaurant'), findsNothing);
  });

  testWidgets('a landmark gets a plain Call button, its period and highlights',
      (tester) async {
    repo.onGet = (_) async => Place.fromJson({
          ..._restaurant().toJson(),
          'type': 'landmark',
          'category': 'religious_historical',
          'era': 'Umayyad',
          'price_label': 'مجاني',
          'highlights': ['The mosaics'],
          'latitude': 33.51,
          'longitude': 36.29,
        });

    await pump(tester, const PlaceDetailsScreen(placeId: 3),
        brightness: Brightness.light);
    await settle(tester);

    expect(find.text('Call'), findsOneWidget);
    expect(find.text('Call to ask about visiting.'), findsOneWidget);
    expect(find.text('Umayyad'), findsOneWidget);
    expect(find.text('The mosaics'), findsOneWidget);
    expect(find.text('Free'), findsOneWidget, reason: 'guests see it too');
    expect(find.text('Directions'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a skeleton is shown while loading, then an error with retry',
      (tester) async {
    final gate = Completer<Place?>();
    repo.onGet = (_) => gate.future;

    await pump(tester, const PlaceDetailsScreen(placeId: 3));
    await tester.pump();
    expect(find.text('Offers at this place'), findsOneWidget);

    gate.completeError(const ApiException('Something went wrong.'));
    await settle(tester);

    expect(find.text('Try again'), findsOneWidget);
    repo.onGet = (_) async => _restaurant();
    await tester.tap(find.text('Try again'));
    await settle(tester);
    expect(find.text('Call the restaurant'), findsOneWidget);
  });
}
