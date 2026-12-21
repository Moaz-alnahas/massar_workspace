import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:massar/app/core/network/network_status.dart';
import 'package:massar/app/screens/search/bloc/search_bloc.dart';
import 'package:massar/app/screens/search/bloc/search_event.dart';
import 'package:massar/app/screens/search/bloc/search_state.dart';
import 'package:massar/app/screens/search/core/search_model.dart';

import 'helpers/search_fakes.dart';

/// Waits until the bloc reaches a state matching [test].
Future<SearchState> settle(SearchBloc bloc, bool Function(SearchState) test) =>
    bloc.stream.firstWhere(test).timeout(const Duration(seconds: 2));

void main() {
  late FakeSearchRepository repo;
  late SearchBloc bloc;

  setUp(() {
    repo = FakeSearchRepository();
    bloc = SearchBloc(searchRepository: repo);
  });

  tearDown(() => bloc.close());

  test('starts in progress (the home page convention)', () {
    expect(bloc.state.status, NetworkStatus.inProgress);
    expect(bloc.state.places, isEmpty);
  });

  test('start: success with places, pagination and cities', () async {
    repo.onSearch = (_, __) async => page([1, 2], total: 2);
    repo.onProvinces = () async => [province(3, 'Damascus')];

    bloc.add(SearchStartedEvent());
    final state = await settle(bloc, (s) => s.status.isSuccess);

    expect(state.places.map((p) => p.id), [1, 2]);
    expect(state.pagination.total, 2);
    expect(state.provinces.single.name, 'Damascus');
    expect(state.errorMessage, isNull);
  });

  test('an EMPTY result is success (shows "No results"), not failure',
      () async {
    repo.onSearch = (_, __) async => const SearchResult();

    bloc.add(SearchStartedEvent());
    final state = await settle(bloc, (s) => !s.status.isInProgress);

    expect(state.status, NetworkStatus.success);
    expect(state.places, isEmpty);
  });

  test('repository error -> failure with the message', () async {
    repo.onSearch = (_, __) async => throw Exception('Server Error');

    bloc.add(SearchStartedEvent());
    final state = await settle(bloc, (s) => s.status.isFailure);

    expect(state.errorMessage, contains('Server Error'));
  });

  test('retry after a failure recovers', () async {
    repo.onSearch = (_, __) async => throw Exception('offline');
    bloc.add(SearchStartedEvent());
    await settle(bloc, (s) => s.status.isFailure);

    repo.onSearch = (_, __) async => page([7]);
    bloc.add(SearchSubmittedEvent(bloc.state.filters));
    final state = await settle(bloc, (s) => s.status.isSuccess);

    expect(state.places.single.id, 7);
    expect(state.errorMessage, isNull, reason: 'the old error is cleared');
  });

  test('submit sends the filters from page 1 and keeps them in state',
      () async {
    repo.onSearch = (_, __) async => page([1]);
    const filters = SearchFilters(
      query: 'sultan',
      category: 'heritage_souqs',
      provinceId: 3,
      sortBy: 'name',
      sortOrder: 'asc',
    );

    bloc.add(const SearchSubmittedEvent(filters));
    final state = await settle(bloc, (s) => s.status.isSuccess);

    expect(repo.calls.single.filters, filters);
    expect(repo.calls.single.page, 1);
    expect(state.filters, filters);
  });

  test('cities are fetched once, not on every search', () async {
    repo.onSearch = (_, __) async => page([1]);
    repo.onProvinces = () async => [province(3, 'Damascus')];

    bloc.add(SearchStartedEvent());
    await settle(bloc, (s) => s.status.isSuccess);

    bloc.add(SearchSubmittedEvent(bloc.state.filters.withCategory('hotel')));
    await settle(bloc, (s) => s.filters.category == 'hotel' && s.status.isSuccess);

    expect(repo.provinceCalls, 1);
  });

  test('a slow, superseded search cannot overwrite the newer results',
      () async {
    final slow = Completer<SearchResult>();
    repo.onSearch = (filters, _) {
      if (filters.query == 'old') return slow.future;
      return Future.value(page([2]));
    };

    bloc.add(SearchSubmittedEvent(const SearchFilters(query: 'old')));
    await Future<void>.delayed(Duration.zero);
    bloc.add(SearchSubmittedEvent(const SearchFilters(query: 'new')));
    await settle(bloc, (s) => s.status.isSuccess && s.filters.query == 'new');

    slow.complete(page([1])); // the old request finally answers
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(bloc.state.filters.query, 'new');
    expect(bloc.state.places.single.id, 2);
  });

  group('load more', () {
    test('appends the next page and skips duplicates', () async {
      repo.onSearch = (_, pageNumber) async => pageNumber == 1
          ? page([1, 2], current: 1, last: 2, total: 3)
          : page([2, 3], current: 2, last: 2, total: 3);

      bloc.add(SearchStartedEvent());
      await settle(bloc, (s) => s.status.isSuccess);

      bloc.add(LoadMoreSearchEvent());
      final state =
          await settle(bloc, (s) => s.pagination.currentPage == 2);

      expect(state.places.map((p) => p.id), [1, 2, 3]);
      expect(state.isLoadingMore, isFalse);
      expect(repo.calls.last.page, 2);
    });

    test('does nothing when there is no next page', () async {
      repo.onSearch = (_, __) async => page([1], current: 1, last: 1);

      bloc.add(SearchStartedEvent());
      await settle(bloc, (s) => s.status.isSuccess);
      final callsBefore = repo.calls.length;

      bloc.add(LoadMoreSearchEvent());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(repo.calls.length, callsBefore);
    });

    test('a failure keeps the results on screen and reports the error',
        () async {
      repo.onSearch = (_, pageNumber) async => pageNumber == 1
          ? page([1, 2], current: 1, last: 2)
          : throw Exception('connection lost');

      bloc.add(SearchStartedEvent());
      await settle(bloc, (s) => s.status.isSuccess);

      bloc.add(LoadMoreSearchEvent());
      final state = await settle(bloc, (s) => s.errorMessage != null);

      expect(state.status, NetworkStatus.success,
          reason: 'must not blank the list with the error screen');
      expect(state.places.map((p) => p.id), [1, 2]);
      expect(state.isLoadingMore, isFalse);
    });

    test('ignores repeated triggers while a page is already loading',
        () async {
      final gate = Completer<SearchResult>();
      repo.onSearch = (_, pageNumber) => pageNumber == 1
          ? Future.value(page([1], current: 1, last: 3))
          : gate.future;

      bloc.add(SearchStartedEvent());
      await settle(bloc, (s) => s.status.isSuccess);

      bloc.add(LoadMoreSearchEvent());
      bloc.add(LoadMoreSearchEvent());
      bloc.add(LoadMoreSearchEvent());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(repo.calls.where((c) => c.page == 2), hasLength(1));
      gate.complete(page([2], current: 2, last: 3));
    });
  });

  group('SearchFilters', () {
    test('withCategory(null) really clears the type', () {
      final filters = const SearchFilters(category: 'heritage_souqs').withCategory(null);
      expect(filters.category, isNull);
      expect(filters.toQueryParameters().containsKey('type'), isFalse);
    });

    test('long queries are capped at the 255 chars the API accepts', () {
      final filters = SearchFilters(query: 'a' * 400);
      expect(filters.toQueryParameters()['query'], hasLength(255));
    });
  });
}
