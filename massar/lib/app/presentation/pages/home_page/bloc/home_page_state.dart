// home_page_state.dart
import 'package:equatable/equatable.dart';
import 'package:massar/app/presentation/pages/home_page/model/offers_model.dart';

abstract class HomePageState extends Equatable {
  const HomePageState();

  @override
  List<Object?> get props => [];
}

class HomePageInitial extends HomePageState {}

class HomePageLoading extends HomePageState {}

class HomePageLoaded extends HomePageState {
  final List<OfferData> offers;
  const HomePageLoaded(this.offers);

  @override
  List<Object?> get props => [offers];
}

class HomePageError extends HomePageState {
  final String message;
  const HomePageError(this.message);

  @override
  List<Object?> get props => [message];
}
