import 'package:equatable/equatable.dart';
import 'package:massar/app/core/model/models.dart';
import 'package:massar/app/core/network/network_status.dart';

class PlaceDetailsState extends Equatable {
  final NetworkStatus status;

  /// The loaded place; null until the first answer.
  final Place? place;

  /// The API answered, but the place does not exist (any more).
  final bool notFound;
  final String? errorMessage;

  const PlaceDetailsState({
    this.status = NetworkStatus.initial,
    this.place,
    this.notFound = false,
    this.errorMessage,
  });

  PlaceDetailsState copyWith({
    NetworkStatus? status,
    Place? place,
    bool? notFound,
    String? errorMessage,
  }) {
    return PlaceDetailsState(
      status: status ?? this.status,
      place: place ?? this.place,
      notFound: notFound ?? this.notFound,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  @override
  List<Object?> get props =>
      [status, place?.id, place?.offers.length, notFound, errorMessage];
}
