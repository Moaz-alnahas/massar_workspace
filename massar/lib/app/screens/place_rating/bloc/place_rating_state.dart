import 'package:equatable/equatable.dart';
import 'package:massar/app/core/network/network_status.dart';

enum RatingAction { none, saved, removed }

class PlaceRatingState extends Equatable {
  final double average;
  final int count;
  final int? myRating;
  final String? myComment;

  /// [NetworkStatus.inProgress] while a save/remove runs.
  final NetworkStatus status;
  final RatingAction lastAction;
  final String? errorMessage;

  const PlaceRatingState({
    this.average = 0,
    this.count = 0,
    this.myRating,
    this.myComment,
    this.status = NetworkStatus.initial,
    this.lastAction = RatingAction.none,
    this.errorMessage,
  });

  bool get isSaving => status == NetworkStatus.inProgress;

  PlaceRatingState copyWith({
    double? average,
    int? count,
    int? myRating,
    String? myComment,
    bool clearMine = false,
    NetworkStatus? status,
    RatingAction? lastAction,
    String? errorMessage,
  }) =>
      PlaceRatingState(
        average: average ?? this.average,
        count: count ?? this.count,
        myRating: clearMine ? null : (myRating ?? this.myRating),
        myComment: clearMine ? null : (myComment ?? this.myComment),
        status: status ?? this.status,
        lastAction: lastAction ?? this.lastAction,
        errorMessage: errorMessage,
      );

  @override
  List<Object?> get props =>
      [average, count, myRating, myComment, status, lastAction, errorMessage];
}
