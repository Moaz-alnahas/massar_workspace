import 'package:equatable/equatable.dart';
import 'package:massar/app/core/model/models.dart';

abstract class PlaceRatingEvent extends Equatable {
  const PlaceRatingEvent();

  @override
  List<Object?> get props => [];
}

/// The place was (re)loaded: take its numbers, unless a save is running.
class PlaceRatingSynced extends PlaceRatingEvent {
  final Place place;
  const PlaceRatingSynced(this.place);

  @override
  List<Object?> get props => [place.id, place.rating, place.ratingsCount, place.myRating];
}

/// Save the user's stars (1-5) and optional comment.
class PlaceRatingSubmitted extends PlaceRatingEvent {
  final int stars;
  final String? comment;
  const PlaceRatingSubmitted(this.stars, {this.comment});

  @override
  List<Object?> get props => [stars, comment];
}

/// Remove the user's rating.
class PlaceRatingRemoved extends PlaceRatingEvent {
  const PlaceRatingRemoved();
}
