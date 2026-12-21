import 'dart:async';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:massar/app/core/model/models.dart';
import 'package:massar/app/core/secure_storage/secure_storage.dart';
import 'package:massar/app/screens/favorites/bloc/favorites_bloc.dart';
import 'package:massar/app/screens/favorites/bloc/favorites_event.dart';
import 'package:massar/app/screens/favorites/core/favorites_repository.dart';
import 'package:massar/app/screens/favorites/core/favorites_service.dart';

/// Every save waits until the test answers it.
class _Repository implements FavoritesRepository {
  final calls = <(String, Completer<void>)>[];

  Future<void> _call(String name) {
    final answer = Completer<void>();
    calls.add((name, answer));
    return answer.future;
  }

  @override
  FavoritesService get service => throw UnimplementedError();
  @override
  Future<void> add(int placeId) => _call('add');
  @override
  Future<void> remove(int placeId) => _call('remove');
  @override
  Future<List<Place>> getFavorites() async => [];
}

void main() {
  late _Repository repository;
  late FavoritesBloc bloc;
  final place = Place.fromJson({'id': 1, 'name': 'A'});

  setUp(() {
    place.isFavorite = false;
    repository = _Repository();
    bloc = FavoritesBloc(repository: repository);
  });
  tearDown(() => bloc.close());

  Future<void> tap() async {
    bloc.add(FavoriteToggled(place));
    await pumpEventQueue();
  }

  Future<void> answer(int call, {bool fails = false}) async {
    final completer = repository.calls[call].$2;
    fails ? completer.completeError('no') : completer.complete();
    await pumpEventQueue();
  }

  List<String> sent() => [for (final (name, _) in repository.calls) name];

  test('every tap shows at once; the last one is what gets saved', () async {
    await tap();
    expect(bloc.state.isFavorite(place), isTrue);
    await tap(); // the first save has not finished
    expect(bloc.state.isFavorite(place), isFalse);
    expect(bloc.state.places, isEmpty);
    expect(sent(), ['add']);

    await answer(0);
    expect(sent(), ['add', 'remove']);
    await answer(1);
    expect(bloc.state.isFavorite(place), isFalse);
    expect(bloc.state.pending, isEmpty);
  });

  test('two quick extra taps cancel out: nothing more is sent', () async {
    await tap();
    await tap();
    await tap();
    await answer(0);
    expect(sent(), ['add']);
    expect(bloc.state.places.single.id, 1);
    expect(bloc.state.pending, isEmpty);
  });

  test('a failed save puts the heart back and reports it', () async {
    await tap();
    await answer(0, fails: true);
    expect(bloc.state.isFavorite(place), isFalse);
    expect(bloc.state.places, isEmpty);
    expect(bloc.state.toggleErrorCount, 1);
  });

  test('logging out during a save leaves nothing behind', () async {
    await tap();
    bloc.add(const FavoritesCleared());
    await pumpEventQueue();
    await answer(0);
    expect(sent(), ['add']);
    expect(bloc.state.places, isEmpty);
    expect(bloc.state.known, isEmpty);
  });

  test('the phone storage is read once per value', () async {
    FlutterSecureStorage.setMockInitialValues({'token': 'a'});
    expect(await SecureStorage().getToken(), 'a');
    FlutterSecureStorage.setMockInitialValues({'token': 'b'});
    expect(await SecureStorage().getToken(), 'a');
    await SecureStorage().setToken('c');
    expect(await SecureStorage().getToken(), 'c');
    await SecureStorage().logout();
    expect(await SecureStorage().getToken(), isNull);
  });
}
