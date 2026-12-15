import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:massar/app/core/bloc/app_bloc.dart';
import 'package:massar/app/core/bloc/app_event.dart';
import 'package:massar/app/core/di.dart';
import 'package:massar/app/core/model/models.dart';
import 'package:massar/app/core/network/network_status.dart';
import 'package:massar/app/core/resource/sizer_utils.dart';
import 'package:massar/app/core/resource/theme_manager.dart';
import 'package:massar/app/core/secure_storage/secure_storage.dart';
import 'package:massar/app/screens/place_rating/bloc/place_rating_bloc.dart';
import 'package:massar/app/screens/place_rating/bloc/place_rating_event.dart';
import 'package:massar/app/screens/place_rating/bloc/place_rating_state.dart';
import 'package:massar/app/screens/place_rating/core/place_rating_service.dart';
import 'package:massar/app/screens/place_details/widget/rating_stars.dart';
import 'package:massar/app/screens/place_rating/widget/place_rating_card.dart';

import 'helpers/app_test_helpers.dart';
import 'helpers/rating_fakes.dart';

Place _place({double rating = 4, int count = 2, int? mine}) => Place.fromJson({
      'id': 7,
      'name': 'Beit Jabri',
      'type': 'restaurant',
      'description': '',
      'rating_avg': rating,
      'ratings_count': count,
      'my_rating': mine,
    });

void main() {
  late FakeRatingRepository repo;
  late PlaceRatingBloc bloc;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    repo = FakeRatingRepository();
    bloc = PlaceRatingBloc(repository: repo, placeId: 7);
  });

  tearDown(() => bloc.close());

  group('PlaceRatingBloc', () {
    test('takes the numbers from the loaded place', () async {
      bloc.add(PlaceRatingSynced(_place(mine: 5)));
      await pumpEventQueue();
      expect(bloc.state.average, 4);
      expect(bloc.state.count, 2);
      expect(bloc.state.myRating, 5);
    });

    test('a first rating shows the new average at once, then the server one',
        () async {
      final reply = Completer<RatingSummary>();
      repo.onSave = (_, __, ___) => reply.future;
      bloc.add(PlaceRatingSynced(_place()));
      await pumpEventQueue();

      bloc.add(const PlaceRatingSubmitted(1, comment: 'meh'));
      await pumpEventQueue();
      // (4 * 2 + 1) / 3 = 3
      expect(bloc.state.average, 3);
      expect(bloc.state.count, 3);
      expect(bloc.state.myRating, 1);
      expect(bloc.state.isSaving, isTrue);

      reply.complete(const RatingSummary(
          average: 3.1, count: 3, myRating: 1, myComment: 'meh'));
      await pumpEventQueue();
      expect(bloc.state.average, 3.1);
      expect(bloc.state.status, NetworkStatus.success);
      expect(bloc.state.lastAction, RatingAction.saved);
      expect(repo.saveCalls.single, (7, 1, 'meh'));
    });

    test('changing my rating keeps the count', () async {
      final reply = Completer<RatingSummary>();
      repo.onSave = (_, __, ___) => reply.future;
      bloc.add(PlaceRatingSynced(_place(rating: 4, count: 2, mine: 3)));
      await pumpEventQueue();

      bloc.add(const PlaceRatingSubmitted(5));
      await pumpEventQueue();
      // (8 - 3 + 5) / 2 = 5
      expect(bloc.state.average, 5);
      expect(bloc.state.count, 2);
      reply.complete(const RatingSummary(average: 5, count: 2, myRating: 5));
      await pumpEventQueue();
    });

    test('a failed save puts the old numbers back and keeps the message',
        () async {
      repo.onSave = (_, __, ___) async => throw Exception('No connection');
      bloc.add(PlaceRatingSynced(_place()));
      await pumpEventQueue();

      bloc.add(const PlaceRatingSubmitted(5));
      await pumpEventQueue();
      expect(bloc.state.average, 4);
      expect(bloc.state.count, 2);
      expect(bloc.state.myRating, isNull);
      expect(bloc.state.status, NetworkStatus.failure);
      expect(bloc.state.errorMessage, 'No connection');
    });

    test('removing my rating takes it out of the average', () async {
      final reply = Completer<RatingSummary>();
      repo.onRemove = (_) => reply.future;
      bloc.add(PlaceRatingSynced(_place(rating: 4, count: 2, mine: 5)));
      await pumpEventQueue();

      bloc.add(const PlaceRatingRemoved());
      await pumpEventQueue();
      expect(bloc.state.average, 3);
      expect(bloc.state.count, 1);
      expect(bloc.state.myRating, isNull);

      reply.complete(const RatingSummary(average: 3, count: 1));
      await pumpEventQueue();
      expect(bloc.state.lastAction, RatingAction.removed);
      expect(repo.removeCalls, [7]);
    });

    test('a failed remove brings my rating back', () async {
      repo.onRemove = (_) async => throw Exception('Server error');
      bloc.add(PlaceRatingSynced(_place(mine: 5)));
      await pumpEventQueue();

      bloc.add(const PlaceRatingRemoved());
      await pumpEventQueue();
      expect(bloc.state.myRating, 5);
      expect(bloc.state.count, 2);
      expect(bloc.state.status, NetworkStatus.failure);
    });

    test('out-of-range stars are ignored', () async {
      bloc.add(const PlaceRatingSubmitted(6));
      await pumpEventQueue();
      expect(repo.saveCalls, isEmpty);
    });
  });

  group('PlaceRatingCard', () {
    setUpAll(loadAppFonts);
    setUp(() async => locator.reset());

    Future<void> pump(WidgetTester tester,
        {required bool loggedIn,
        double width = 1080,
        TextDirection direction = TextDirection.ltr}) async {
      tester.view.physicalSize = Size(width, 2400);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final appBloc = AppBloc(FakeAuthRepository());
      addTearDown(appBloc.close);
      if (loggedIn) {
        await secureStorage.saveSession('tok', testUser());
        appBloc.add(LoginRequested());
      }
      // Made inside the test zone so its async work follows the fake clock.
      unawaited(bloc.close());
      bloc = PlaceRatingBloc(repository: repo, placeId: 7)
        ..add(PlaceRatingSynced(_place()));

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<AppBloc>.value(value: appBloc),
            BlocProvider<PlaceRatingBloc>.value(value: bloc),
          ],
          child: Sizer(
            builder: (_, __, ___) => MaterialApp(
              theme: getApplicationTheme(brightness: Brightness.dark),
              home: Directionality(
                textDirection: direction,
                child: const Scaffold(
                  body: SingleChildScrollView(child: PlaceRatingCard()),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
    }

    testWidgets('a guest sees the average and is asked to sign in',
        (tester) async {
      await pump(tester, loggedIn: false);
      expect(find.text('4.0'), findsOneWidget);
      expect(find.text('2 ratings'), findsOneWidget);
      expect(find.text('Sign in to rate this place'), findsOneWidget);
      expect(find.byTooltip('5 stars'), findsNothing);
    });

    testWidgets('a signed-in user rates with a comment and sees it at once',
        (tester) async {
      await pump(tester, loggedIn: true);
      expect(find.text('Rate this place'), findsOneWidget);

      await tester.tap(find.byTooltip('4 stars'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Great view');
      await tester.tap(find.text('Save rating'));
      await tester.pumpAndSettle();

      expect(repo.saveCalls.single, (7, 4, 'Great view'));
      expect(find.text('Your rating'), findsOneWidget);
      expect(find.text('“Great view”'), findsOneWidget);
      expect(find.text('Thanks! Your rating was saved'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    // The stars, the average and the count sit on the card's centre line,
    // in both directions, before and after rating, narrow and wide.
    for (final direction in TextDirection.values) {
      for (final width in [720.0, 1440.0]) {
        testWidgets(
            'everything is centred: ${direction.name}, ${width.toInt()}px',
            (tester) async {
          await pump(tester,
              loggedIn: true, width: width, direction: direction);

          void expectCentred(String when) {
            final card = tester.getRect(find.byType(PlaceRatingCard));
            final summary = tester
                .getRect(find.byKey(const ValueKey('rating_summary')).first);
            final stars = tester.getRect(find
                .descendant(
                  of: find.byKey(const ValueKey('rating_summary')),
                  matching: find.byType(RatingStars),
                )
                .first);
            final average = tester
                .getRect(find.text(bloc.state.average.toStringAsFixed(1)));
            final tap = tester.getRect(find.byTooltip('5 stars').first);
            final tapFirst = tester.getRect(find.byTooltip('1 star').first);
            final tapRow = Rect.fromLTRB(
              tap.left < tapFirst.left ? tap.left : tapFirst.left,
              tap.top,
              tap.right > tapFirst.right ? tap.right : tapFirst.right,
              tap.bottom,
            );
            for (final (name, rect) in [
              ('summary', summary),
              ('stars', stars),
              ('tap stars', tapRow),
            ]) {
              expect((rect.center.dx - card.center.dx).abs(), lessThan(1.5),
                  reason: '$name off centre $when');
            }
            expect((average.center.dx - card.center.dx).abs(), lessThan(14),
                reason: 'average off centre $when');
          }

          expectCentred('before rating');

          await tester.tap(find.byTooltip('4 stars'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Save rating'));
          await tester.pumpAndSettle();
          expect(find.text('Your rating'), findsOneWidget);
          expectCentred('after rating');
          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}
