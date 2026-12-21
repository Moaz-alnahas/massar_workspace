import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:massar/app/core/bloc/app_bloc.dart';
import 'package:massar/app/core/bloc/app_event.dart';
import 'package:massar/app/core/di.dart';
import 'package:massar/app/core/resource/sizer_utils.dart';
import 'package:massar/app/core/resource/theme_manager.dart';
import 'package:massar/app/screens/google_sign_in/bloc/google_sign_in_bloc.dart';
import 'package:massar/app/screens/login/bloc/login_bloc.dart';
import 'package:massar/app/screens/login/view/login_screen.dart';
import 'package:massar/app/screens/search/bloc/search_bloc.dart';
import 'package:massar/app/screens/search/core/search_model.dart';
import 'package:massar/app/screens/search/view/search_page.dart';

import 'helpers/app_test_helpers.dart';
import 'helpers/search_fakes.dart';

/// The loading state: result cards drawn as skeleton bones.
Finder loader() => find.byWidgetPredicate(
      (w) => w is Skeletonizer && w.enabled,
    );

void main() {
  late FakeSearchRepository repo;
  late AppBloc appBloc;

  setUpAll(loadAppFonts);

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    await locator.reset();
    repo = FakeSearchRepository();
    repo.onSearch = (_, __) async => page([1, 2]);
    repo.onProvinces = () async => [province(3, 'Damascus')];
    locator.registerFactory<SearchBloc>(
      () => SearchBloc(searchRepository: repo),
    );
    // "Sign in to view price" opens the real login screen.
    locator.registerFactory<LoginBloc>(
      () => LoginBloc(authRepository: FakeAuthRepository()),
    );
    locator.registerFactory<GoogleSignInBloc>(() => GoogleSignInBloc(
        authRepository: FakeAuthRepository(), google: FakeGoogleSignInClient()));
  });

  tearDown(() async {
    await locator.reset();
  });

  Future<void> pumpPage(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // Created here (not in setUp) so its events run in the test's own
    // fake-async zone and are flushed by tester.pump().
    appBloc = AppBloc(FakeAuthRepository());
    addTearDown(appBloc.close);

    await tester.pumpWidget(
      BlocProvider<AppBloc>.value(
        value: appBloc,
        child: Sizer(
          builder: (_, __, ___) => MaterialApp(
            theme: getApplicationTheme(),
            home: const SearchPage(),
          ),
        ),
      ),
    );
    await settle(tester);
  }

  testWidgets('shows the loader while searching, then the results',
      (tester) async {
    final gate = Completer<SearchResult>();
    repo.onSearch = (_, __) => gate.future;

    await pumpPage(tester);
    expect(loader(), findsOneWidget);
    expect(find.text('Place 1'), findsNothing);

    gate.complete(page([1, 2], total: 2));
    await settle(tester);

    expect(loader(), findsNothing);
    expect(find.text('Place 1'), findsOneWidget);
    expect(find.text('Place 2'), findsOneWidget);
    expect(find.text('2 results'), findsOneWidget);
  });

  testWidgets('the results counter is grammatical for a single result',
      (tester) async {
    repo.onSearch = (_, __) async => page([1]);

    await pumpPage(tester);

    expect(find.text('1 result'), findsOneWidget);
    expect(find.text('1 results'), findsNothing);
  });

  testWidgets('guest sees "Sign in to view price"; logging in reveals prices',
      (tester) async {
    await pumpPage(tester);

    expect(find.text('Sign in to view price'), findsNWidgets(2));
    expect(find.text(r'$100 - $200'), findsNothing,
        reason: 'guests must not see prices');

    // AppBloc reads the saved token to decide the user is signed in.
    FlutterSecureStorage.setMockInitialValues({'token': 'token-123'});
    appBloc.add(LoginRequested());
    await settle(tester);

    expect(find.text('Sign in to view price'), findsNothing);
    expect(find.text(r'$100 - $200'), findsNWidgets(2));
  });

  testWidgets('tapping "Sign in to view price" opens the login screen',
      (tester) async {
    await pumpPage(tester);

    await tester.tap(find.text('Sign in to view price').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('an empty result shows "No results found", not an error',
      (tester) async {
    repo.onSearch = (_, __) async => const SearchResult();

    await pumpPage(tester);

    expect(find.text('No results found'), findsOneWidget);
    expect(find.text('Try again'), findsNothing);
  });

  testWidgets('a failure shows the error screen and "Try again" retries',
      (tester) async {
    repo.onSearch = (_, __) async => throw Exception('offline');
    await pumpPage(tester);

    expect(find.text('Try again'), findsOneWidget);

    repo.onSearch = (_, __) async => page([5]);
    await tester.tap(find.text('Try again'));
    await settle(tester);

    expect(find.text('Place 5'), findsOneWidget);
    expect(find.text('Try again'), findsNothing);
  });

  testWidgets('typing a word and tapping search sends it to the API',
      (tester) async {
    await pumpPage(tester);

    await tester.enterText(find.byType(TextField), 'sultan');
    await tester.tap(find.byIcon(Icons.search));
    await settle(tester);

    expect(repo.calls.last.filters.query, 'sultan');
    expect(repo.calls.last.page, 1);
  });

  testWidgets('the keyboard "search" action also submits', (tester) async {
    await pumpPage(tester);

    await tester.enterText(find.byType(TextField), 'قلعة');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await settle(tester);

    expect(repo.calls.last.filters.query, 'قلعة');
  });

  testWidgets('type chips filter, and keep the text already typed',
      (tester) async {
    await pumpPage(tester);

    await tester.enterText(find.byType(TextField), 'sultan');
    await tester.tap(find.text('Religious & Historical'));
    await settle(tester);

    expect(repo.calls.last.filters.category, 'religious_historical');
    expect(repo.calls.last.filters.query, 'sultan');

    await tester.tap(find.text('All'));
    await settle(tester);
    expect(repo.calls.last.filters.category, isNull);
  });

  testWidgets('the city dropdown lists cities from the API and filters',
      (tester) async {
    await pumpPage(tester);

    await tester.tap(find.text('All cities'));
    await settle(tester);
    await tester.tap(find.text('Damascus').last);
    await settle(tester);

    expect(repo.calls.last.filters.provinceId, 3);
  });

  testWidgets('the sort dropdown changes sort field and direction',
      (tester) async {
    await pumpPage(tester);

    await tester.tap(find.text('Top rated'));
    await settle(tester);
    await tester.tap(find.text('Name (A-Z)').last);
    await settle(tester);

    expect(repo.calls.last.filters.sortBy, 'name');
    expect(repo.calls.last.filters.sortOrder, 'asc');
  });

  testWidgets('a place with an image renders without crashing',
      (tester) async {
    repo.onSearch = (_, __) async => SearchResult(
          places: [
            place(1, images: ['/storage/places/a.jpg']),
          ],
        );

    await pumpPage(tester);

    expect(find.text('Place 1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

/// Pumps a few frames (not pumpAndSettle: the loader gif never settles).
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pump(const Duration(milliseconds: 300));
}
