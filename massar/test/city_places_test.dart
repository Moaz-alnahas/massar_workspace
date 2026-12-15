import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:massar/app/core/bloc/app_bloc.dart';
import 'package:massar/app/core/di.dart';
import 'package:massar/app/core/l10n/app_strings.dart';
import 'package:massar/app/core/model/models.dart';
import 'package:massar/app/core/network/dio_service.dart';
import 'package:massar/app/core/network/network_status.dart';
import 'package:massar/app/core/resource/sizer_utils.dart';
import 'package:massar/app/core/resource/theme_manager.dart';
import 'package:massar/app/core/settings/settings_bloc.dart';
import 'package:massar/app/core/settings/settings_state.dart';
import 'package:massar/app/core/widget/app_skeleton.dart';
import 'package:massar/app/core/widget/place_list_card.dart';
import 'package:massar/app/screens/city/bloc/cities_bloc.dart';
import 'package:massar/app/screens/city/core/cities_rep.dart';
import 'package:massar/app/screens/city/core/cities_service.dart';
import 'package:massar/app/screens/city/view/cities_page.dart';
import 'package:massar/app/screens/city_places/bloc/city_places_bloc.dart';
import 'package:massar/app/screens/city_places/bloc/city_places_event.dart';
import 'package:massar/app/screens/city_places/core/city_places_repository.dart';
import 'package:massar/app/screens/city_places/core/city_places_service.dart';
import 'package:massar/app/screens/city_places/view/city_places_screen.dart';

import 'helpers/app_test_helpers.dart';

Place _place(int id, String type, {String? phone}) => Place.fromJson({
      'id': id,
      'name': 'مكان $id',
      'name_en': '${type == 'hotel' ? 'Hotel' : 'Restaurant'} $id',
      'type': type,
      'description': 'وصف',
      'description_en': 'Description',
      'rating_avg': 4,
      'ratings_count': 3,
      'phone': phone,
    });

/// A city with 30 restaurants (ids 1-30) and 12 hotels (ids 101-112).
final _all = [
  for (var i = 1; i <= 30; i++)
    _place(i, 'restaurant', phone: i.isOdd ? '+963 11 000 00$i' : null),
  for (var i = 101; i <= 112; i++) _place(i, 'hotel'),
];

class _FakeCityPlacesRepository extends CityPlacesRepository {
  _FakeCityPlacesRepository()
      : super(service: CityPlacesService(DioService(Dio())));

  final calls = <(String?, String?, int)>[];
  bool fail = false;
  int? failOnPage;
  Completer<void>? gate;

  @override
  Future<CityPlacesPage> getPage(
    int provinceId, {
    String? type,
    String? query,
    int page = 1,
  }) async {
    calls.add((type, query, page));
    await gate?.future;
    if (fail || failOnPage == page) throw Exception('offline');
    final matching = _all
        .where((p) => type == null || p.type == type)
        .where((p) =>
            query == null ||
            query.isEmpty ||
            p.nameEn!.toLowerCase().contains(query.toLowerCase()))
        .toList();
    const per = 20;
    final last = matching.isEmpty ? 1 : ((matching.length - 1) ~/ per) + 1;
    return CityPlacesPage(
      places: matching.skip((page - 1) * per).take(per).toList(),
      currentPage: page,
      lastPage: last,
      total: matching.length,
      counts: const {'all': 42, 'restaurant': 30, 'hotel': 12},
    );
  }
}

class _FakeCitiesRepository extends CitiesRepository {
  _FakeCitiesRepository() : super(service: CitiesService(DioService(Dio())));

  @override
  Future<ProvinceData?> getProvinceById(int id) async => ProvinceData.fromJson({
        'province': {
          'id': id,
          'name': 'دمشق',
          'name_en': 'Damascus',
          'image': '',
          'description': 'عاصمة سوريا.',
          'description_en': 'The capital of Syria.',
          'places_count': 42,
          'restaurants_count': 30,
          'hotels_count': 12,
        },
        'places': [
          for (final p in _all.take(4))
            {
              'id': p.id,
              'name': p.name,
              'name_en': p.nameEn,
              'type': p.type,
              'description': '',
              'phone': p.phone,
            },
        ],
        'offers': [],
      });
}

void main() {
  late _FakeCityPlacesRepository repo;

  setUpAll(loadAppFonts);

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    await locator.reset();
    repo = _FakeCityPlacesRepository();
    locator.registerFactoryParam<CityPlacesBloc, int, String?>(
      (id, type) =>
          CityPlacesBloc(repository: repo, provinceId: id, initialType: type),
    );
    locator.registerFactory<CitiesBloc>(
        () => CitiesBloc(citiesRepository: _FakeCitiesRepository()));
  });

  tearDown(() => locator.reset());

  group('CityPlacesBloc', () {
    test('loads 20, then the next pages, and stops at the end', () async {
      final bloc = CityPlacesBloc(repository: repo, provinceId: 3)
        ..add(const CityPlacesStarted());
      await pumpEventQueue();
      expect(bloc.state.status, NetworkStatus.success);
      expect(bloc.state.places, hasLength(20));
      expect(bloc.state.counts['hotel'], 12);

      bloc.add(const CityPlacesNextPageRequested());
      await pumpEventQueue();
      expect(bloc.state.places, hasLength(40));
      bloc.add(const CityPlacesNextPageRequested());
      await pumpEventQueue();
      expect(bloc.state.places, hasLength(42));
      expect(bloc.state.hasMore, isFalse);

      bloc.add(const CityPlacesNextPageRequested());
      await pumpEventQueue();
      expect(repo.calls, hasLength(3), reason: 'no request past the end');
      await bloc.close();
    });

    test('the type filter starts over with only that type', () async {
      final bloc = CityPlacesBloc(repository: repo, provinceId: 3)
        ..add(const CityPlacesStarted());
      await pumpEventQueue();

      bloc.add(const CityPlacesTypeChanged('hotel'));
      await pumpEventQueue();
      expect(bloc.state.type, 'hotel');
      expect(bloc.state.places.map((p) => p.type).toSet(), {'hotel'});
      expect(bloc.state.places, hasLength(12));
      expect(repo.calls.last, ('hotel', '', 1));
      await bloc.close();
    });

    test('an answer for an old filter is dropped', () async {
      repo.gate = Completer<void>();
      final bloc = CityPlacesBloc(repository: repo, provinceId: 3)
        ..add(const CityPlacesStarted())
        ..add(const CityPlacesTypeChanged('hotel'));
      await pumpEventQueue();
      repo.gate!.complete();
      await pumpEventQueue();
      expect(bloc.state.places.map((p) => p.type).toSet(), {'hotel'});
      await bloc.close();
    });

    test('a failed next page keeps the list and can be retried', () async {
      repo.failOnPage = 2;
      final bloc = CityPlacesBloc(repository: repo, provinceId: 3)
        ..add(const CityPlacesStarted());
      await pumpEventQueue();
      bloc.add(const CityPlacesNextPageRequested());
      await pumpEventQueue();
      expect(bloc.state.places, hasLength(20));
      expect(bloc.state.loadMoreFailed, isTrue);

      repo.failOnPage = null;
      bloc.add(const CityPlacesNextPageRequested());
      await pumpEventQueue();
      expect(bloc.state.places, hasLength(40));
      expect(bloc.state.loadMoreFailed, isFalse);
      await bloc.close();
    });

    test('a failed first page is an error the user can retry', () async {
      repo.fail = true;
      final bloc = CityPlacesBloc(repository: repo, provinceId: 3)
        ..add(const CityPlacesStarted());
      await pumpEventQueue();
      expect(bloc.state.status, NetworkStatus.failure);
      repo.fail = false;
      bloc.add(const CityPlacesStarted());
      await pumpEventQueue();
      expect(bloc.state.status, NetworkStatus.success);
      await bloc.close();
    });
  });

  group('screens', () {
    Future<void> pump(WidgetTester tester, Widget screen,
        {String language = 'en'}) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final appBloc = AppBloc(FakeAuthRepository());
      final settings =
          SettingsBloc(initial: SettingsState(languageCode: language));
      addTearDown(appBloc.close);
      addTearDown(settings.close);

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<AppBloc>.value(value: appBloc),
            BlocProvider<SettingsBloc>.value(value: settings),
          ],
          child: Sizer(
            builder: (_, __, ___) => MaterialApp(
              theme: getApplicationTheme(brightness: Brightness.dark),
              locale: Locale(language),
              supportedLocales: const [Locale('en'), Locale('ar')],
              localizationsDelegates: const [
                AppStrings.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              home: screen,
            ),
          ),
        ),
      );
    }

    Future<void> settle(WidgetTester tester) async {
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    testWidgets('the city shows English text, 4 places and Show more',
        (tester) async {
      await pump(tester, const CitiesScreen(id: 3));
      await settle(tester);

      expect(find.text('Damascus'), findsOneWidget);
      expect(find.text('The capital of Syria.'), findsOneWidget);
      expect(find.text('عاصمة سوريا.'), findsNothing);

      final list = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
          find.byKey(const ValueKey('show_all_places')), 300,
          scrollable: list);
      expect(find.text('Restaurant 1'), findsOneWidget);
      expect(find.text('Restaurant 4'), findsOneWidget);
      expect(find.text('Restaurant 5'), findsNothing, reason: 'only 4');
      expect(find.text('Show all 42 places'), findsOneWidget);
      expect(find.text('Restaurants (30)'), findsOneWidget);
      expect(find.text('Hotels (12)'), findsOneWidget);
      // Phone with a Call button on the card, "Not added yet" without one.
      expect(find.text('+963 11 000 001'), findsOneWidget);
      expect(find.byKey(const ValueKey('call_1')), findsOneWidget);
      expect(find.byKey(const ValueKey('call_2')), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Hotels on the city opens the list on hotels only',
        (tester) async {
      await pump(tester, const CitiesScreen(id: 3));
      await settle(tester);
      final list = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
          find.byKey(const ValueKey('open_hotels')), 300,
          scrollable: list);
      await tester.tap(find.byKey(const ValueKey('open_hotels')));
      await settle(tester);

      expect(find.text('Places in Damascus'), findsOneWidget);
      expect(repo.calls.first, ('hotel', '', 1));
      expect(find.text('Hotel 101'), findsOneWidget);
      expect(find.textContaining('Restaurant '), findsNothing);
    });

    testWidgets('Show more: skeleton, chips, infinite scroll and search',
        (tester) async {
      repo.gate = Completer<void>();
      await pump(
        tester,
        const CityPlacesScreen(provinceId: 3, cityName: 'Damascus'),
      );
      await tester.pump();
      expect(find.byType(AppSkeleton), findsOneWidget);
      repo.gate!.complete();
      repo.gate = null;
      await settle(tester);

      expect(find.text('All (42)'), findsOneWidget);
      expect(find.text('Restaurants (30)'), findsOneWidget);
      expect(find.text('Hotels (12)'), findsOneWidget);
      expect(find.text('Restaurant 1'), findsOneWidget);

      // Scrolling to the end loads page 2.
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -6000));
      await settle(tester);
      expect(repo.calls.map((c) => c.$3), contains(2));

      // Restaurants only.
      await tester.drag(find.byType(CustomScrollView), const Offset(0, 8000));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('chip_restaurant')));
      await settle(tester);
      expect(repo.calls.last, ('restaurant', '', 1));
      expect(find.textContaining('Hotel 1'), findsNothing);

      // Search waits for a pause in typing.
      await tester.enterText(
          find.byKey(const ValueKey('city_places_search')), 'Restaurant 7');
      await tester.pump(const Duration(milliseconds: 500));
      await settle(tester);
      expect(repo.calls.last, ('restaurant', 'Restaurant 7', 1));
      expect(
          find.widgetWithText(PlaceListCard, 'Restaurant 7'), findsOneWidget);
      expect(find.text('Restaurant 1'), findsNothing);

      await tester.enterText(
          find.byKey(const ValueKey('city_places_search')), 'zzz');
      await tester.pump(const Duration(milliseconds: 500));
      await settle(tester);
      expect(find.text('No results found'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a failed first page shows the error with retry',
        (tester) async {
      repo.fail = true;
      await pump(
        tester,
        const CityPlacesScreen(provinceId: 3, cityName: 'Damascus'),
      );
      await settle(tester);
      expect(find.text('Try again'), findsWidgets);
      repo.fail = false;
      await tester.tap(find.text('Try again').first);
      await settle(tester);
      expect(find.text('Restaurant 1'), findsOneWidget);
    });

    testWidgets('in Arabic the city and places use the Arabic text',
        (tester) async {
      await pump(tester, const CitiesScreen(id: 3), language: 'ar');
      await settle(tester);
      expect(find.text('دمشق'), findsOneWidget);
      expect(find.text('عاصمة سوريا.'), findsOneWidget);
      expect(find.text('The capital of Syria.'), findsNothing);
    });
  });
}
