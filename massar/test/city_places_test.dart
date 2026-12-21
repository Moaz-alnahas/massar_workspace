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

import 'helpers/app_test_helpers.dart';

const _food = PlaceCategory.restaurantsCafes;
const _souqs = PlaceCategory.heritageSouqs;

Place _place(int id, String category) => Place.fromJson({
      'id': id,
      'name': 'مكان $id',
      'name_en': '${category == _souqs ? 'Souq' : 'Restaurant'} $id',
      'type': category == _food ? 'restaurant' : 'landmark',
      'category': category,
      'era': 'Ottoman',
      'description': 'وصف',
      'description_en': 'Description',
      'rating_avg': 4,
      'ratings_count': 3,
    });

/// A city with 30 restaurants (ids 1-30) and 12 souqs (ids 101-112).
final _all = [
  for (var i = 1; i <= 30; i++)
    _place(i, _food),
  for (var i = 101; i <= 112; i++) _place(i, _souqs),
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
    String? category,
    String? query,
    int page = 1,
  }) async {
    calls.add((category, query, page));
    await gate?.future;
    if (fail || failOnPage == page) throw Exception('offline');
    final matching = _all
        .where((p) => category == null || p.category == category)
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
      counts: const {'all': 42, _food: 30, _souqs: 12},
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
        },
        'places': [
          for (final p in _all.take(4))
            {
              'id': p.id,
              'name': p.name,
              'name_en': p.nameEn,
              'type': p.type,
              'description': '',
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
    locator.registerFactoryParam<CityPlacesBloc, int, void>(
      (id, _) => CityPlacesBloc(repository: repo, provinceId: id),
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
      expect(bloc.state.counts[_souqs], 12);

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

    test('the category filter starts over with only that category', () async {
      final bloc = CityPlacesBloc(repository: repo, provinceId: 3)
        ..add(const CityPlacesStarted());
      await pumpEventQueue();

      bloc.add(const CityPlacesCategoryChanged(_souqs));
      await pumpEventQueue();
      expect(bloc.state.category, _souqs);
      expect(bloc.state.places.map((p) => p.category).toSet(), {_souqs});
      expect(bloc.state.places, hasLength(12));
      expect(repo.calls.last, (_souqs, '', 1));
      await bloc.close();
    });

    test('an answer for an old filter is dropped', () async {
      repo.gate = Completer<void>();
      final bloc = CityPlacesBloc(repository: repo, provinceId: 3)
        ..add(const CityPlacesStarted())
        ..add(const CityPlacesCategoryChanged(_souqs));
      await pumpEventQueue();
      repo.gate!.complete();
      await pumpEventQueue();
      expect(bloc.state.places.map((p) => p.category).toSet(), {_souqs});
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

    testWidgets('the banner, the categories and the first places',
        (tester) async {
      await pump(tester, const CitiesScreen(id: 3));
      await settle(tester);

      expect(find.text('Damascus'), findsOneWidget);
      expect(find.text('دمشق • DAMASCUS'), findsOneWidget);
      expect(find.text('The capital of Syria.'), findsOneWidget);
      expect(find.text('عاصمة سوريا.'), findsNothing);
      expect(find.text('Places in Damascus (42)'), findsOneWidget);
      expect(find.byKey(const ValueKey('chip_all')), findsOneWidget);
      for (final category in PlaceCategory.all) {
        expect(find.byKey(ValueKey('chip_$category')), findsOneWidget);
      }
      expect(find.textContaining('otel'), findsNothing);
      expect(find.text('Restaurant 1'), findsOneWidget);
      expect(find.text('Ottoman'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('skeleton, categories, infinite scroll and search',
        (tester) async {
      repo.gate = Completer<void>();
      await pump(tester, const CitiesScreen(id: 3));
      await settle(tester);
      expect(
        find.byWidgetPredicate((w) => w is AppSkeleton && w.enabled),
        findsOneWidget,
      );
      repo.gate!.complete();
      repo.gate = null;
      await settle(tester);

      // Scrolling to the end loads page 2.
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -6000));
      await settle(tester);
      expect(repo.calls.map((c) => c.$3), contains(2));

      await tester.drag(find.byType(CustomScrollView), const Offset(0, 9000));
      await settle(tester);
      final souqs = find.byKey(const ValueKey('chip_$_souqs'));
      await tester.ensureVisible(souqs);
      await tester.pump();
      await tester.tap(souqs);
      await settle(tester);
      expect(repo.calls.last, (_souqs, '', 1));
      expect(find.text('Souq 101'), findsOneWidget);
      expect(find.textContaining('Restaurant '), findsNothing);
      expect(find.text('Places in Damascus (12)'), findsOneWidget);

      // Search waits for a pause in typing.
      await tester.enterText(
          find.byKey(const ValueKey('city_places_search')), 'Souq 107');
      await tester.pump(const Duration(milliseconds: 500));
      await settle(tester);
      expect(repo.calls.last, (_souqs, 'Souq 107', 1));
      expect(find.widgetWithText(PlaceListCard, 'Souq 107'), findsOneWidget);
      expect(find.text('Souq 101'), findsNothing);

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
      await pump(tester, const CitiesScreen(id: 3));
      await settle(tester);
      final retry = find.text('Try again').first;
      await tester.ensureVisible(retry);
      await tester.pump();
      repo.fail = false;
      await tester.tap(retry);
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
