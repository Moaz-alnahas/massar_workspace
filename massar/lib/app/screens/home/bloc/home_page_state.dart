import 'package:equatable/equatable.dart';
import 'package:massar/app/core/model/models.dart';
import 'package:massar/app/core/network/network_status.dart';

class HomePageState extends Equatable {
  final NetworkStatus status;
  final List<OfferData> offers;
  final List<ProvinceData> provinces;
  final List<Place> topRestaurants;
  final List<Place> topHotels;

  const HomePageState({
    this.offers = const [],
    this.provinces = const [],
    this.topRestaurants = const [],
    this.topHotels = const [],
    this.status = NetworkStatus.inProgress,
  });

  HomePageState copyWith({
    List<OfferData>? offers,
    List<ProvinceData>? provinces,
    List<Place>? topRestaurants,
    List<Place>? topHotels,
    NetworkStatus? status,
  }) {
    return HomePageState(
      offers: offers ?? this.offers,
      provinces: provinces ?? this.provinces,
      topRestaurants: topRestaurants ?? this.topRestaurants,
      topHotels: topHotels ?? this.topHotels,
      status: status ?? this.status,
    );
  }

  @override
  List<Object?> get props =>
      [offers, provinces, topRestaurants, topHotels, status];
}
