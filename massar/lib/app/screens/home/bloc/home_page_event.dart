import 'package:equatable/equatable.dart';

class HomePageEvent extends Equatable {
  const HomePageEvent();

  @override
  List<Object> get props => [];
}

/// Load (or reload) the cities and the offers.
class LoadOffersEvent extends HomePageEvent {
  const LoadOffersEvent();
}
