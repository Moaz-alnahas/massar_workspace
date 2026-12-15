import 'package:equatable/equatable.dart';
import 'package:massar/app/screens/search/core/search_model.dart';

class SearchEvent extends Equatable {
  const SearchEvent();

  @override
  List<Object> get props => [];
}

/// First load of the screen: default filters + the cities for the dropdown.
class SearchStartedEvent extends SearchEvent {}

/// Run a new search (page 1) with the given filters.
class SearchSubmittedEvent extends SearchEvent {
  final SearchFilters filters;

  const SearchSubmittedEvent(this.filters);

  @override
  List<Object> get props => [filters];
}

/// Append the next page of the current search.
class LoadMoreSearchEvent extends SearchEvent {}
