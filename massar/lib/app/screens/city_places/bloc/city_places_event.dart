import 'package:equatable/equatable.dart';

sealed class CityPlacesEvent extends Equatable {
  const CityPlacesEvent();

  @override
  List<Object?> get props => [];
}

/// First page (also used by "Try again" after a failed first page).
class CityPlacesStarted extends CityPlacesEvent {
  const CityPlacesStarted();
}

/// One of `PlaceCategory`, or null for all.
class CityPlacesCategoryChanged extends CityPlacesEvent {
  final String? category;

  const CityPlacesCategoryChanged(this.category);

  @override
  List<Object?> get props => [category];
}

/// The search box text (the screen waits for the user to pause typing).
class CityPlacesQueryChanged extends CityPlacesEvent {
  final String query;

  const CityPlacesQueryChanged(this.query);

  @override
  List<Object?> get props => [query];
}

/// The list reached its end: load the next page.
class CityPlacesNextPageRequested extends CityPlacesEvent {
  const CityPlacesNextPageRequested();
}
