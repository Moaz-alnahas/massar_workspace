import 'package:equatable/equatable.dart';
import 'package:massar/app/core/model/models.dart';

abstract class FavoritesEvent extends Equatable {
  const FavoritesEvent();

  @override
  List<Object?> get props => [];
}

/// Load (or reload) the user's favorites from the backend.
class FavoritesRequested extends FavoritesEvent {
  const FavoritesRequested();
}

/// The heart was tapped: add the place if it is not a favorite, otherwise
/// remove it.
class FavoriteToggled extends FavoritesEvent {
  final Place place;
  const FavoriteToggled(this.place);

  @override
  List<Object?> get props => [place.id];
}

/// The user logged out: forget everything.
class FavoritesCleared extends FavoritesEvent {
  const FavoritesCleared();
}
