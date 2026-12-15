import 'package:equatable/equatable.dart';

sealed class PlaceDetailsEvent extends Equatable {
  const PlaceDetailsEvent();

  @override
  List<Object?> get props => [];
}

/// Load (or reload) the place from the API.
final class PlaceDetailsRequested extends PlaceDetailsEvent {
  const PlaceDetailsRequested();
}
