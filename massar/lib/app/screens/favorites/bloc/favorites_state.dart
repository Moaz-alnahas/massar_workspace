import 'package:equatable/equatable.dart';
import 'package:massar/app/core/model/models.dart';
import 'package:massar/app/core/network/network_status.dart';

class FavoritesState extends Equatable {
  /// Status of loading the list.
  final NetworkStatus status;
  final String? errorMessage;

  /// The user's favorite places, newest first.
  final List<Place> places;

  /// What we know for sure about each place id (from the list or a tap).
  /// A place that is not here falls back to the `is_favorite` the API sent
  /// with it.
  final Map<int, bool> known;

  /// Places whose add/remove request is still on its way.
  final Set<int> pending;

  /// The last add/remove that failed, to show once in a SnackBar.
  final String? toggleError;
  final int toggleErrorCount;

  const FavoritesState({
    this.status = NetworkStatus.initial,
    this.errorMessage,
    this.places = const [],
    this.known = const {},
    this.pending = const {},
    this.toggleError,
    this.toggleErrorCount = 0,
  });

  bool isFavorite(Place place) => known[place.id] ?? place.isFavorite;

  FavoritesState copyWith({
    NetworkStatus? status,
    String? errorMessage,
    List<Place>? places,
    Map<int, bool>? known,
    Set<int>? pending,
    String? toggleError,
    int? toggleErrorCount,
  }) {
    return FavoritesState(
      status: status ?? this.status,
      errorMessage: errorMessage ?? this.errorMessage,
      places: places ?? this.places,
      known: known ?? this.known,
      pending: pending ?? this.pending,
      toggleError: toggleError ?? this.toggleError,
      toggleErrorCount: toggleErrorCount ?? this.toggleErrorCount,
    );
  }

  @override
  List<Object?> get props => [
        status,
        errorMessage,
        places.map((p) => p.id).toList(),
        known,
        pending,
        toggleError,
        toggleErrorCount,
      ];
}
