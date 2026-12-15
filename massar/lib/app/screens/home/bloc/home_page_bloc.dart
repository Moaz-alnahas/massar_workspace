import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:massar/app/core/model/models.dart';
import 'package:massar/app/core/network/network_status.dart';
import 'package:massar/app/screens/home/bloc/home_page_event.dart';
import 'package:massar/app/screens/home/bloc/home_page_state.dart';
import 'package:massar/app/screens/home/core/home_page_repo.dart';

/// Loads the Home tab: the cities and the latest offers, both from the API.
class HomePageBloc extends Bloc<HomePageEvent, HomePageState> {
  final OfferRepository _offerRepository;

  HomePageBloc({required OfferRepository offerRepository})
      : _offerRepository = offerRepository,
        super(const HomePageState()) {
    on<LoadOffersEvent>(getLoadOffersEvent);
  }

  Future<void> getLoadOffersEvent(
      LoadOffersEvent event, Emitter<HomePageState> emit) async {
    emit(state.copyWith(status: NetworkStatus.inProgress));

    try {
      // Both requests at once: the screen waits for the slower one only.
      // The top-rated lists are extras: if they fail, Home still opens
      // without them.
      final (offers, provinces, topRestaurants, topHotels) = await (
        _offerRepository.getOffers(),
        _offerRepository.getProvinces(),
        _optional(_offerRepository.getTopRated('restaurant')),
        _optional(_offerRepository.getTopRated('hotel')),
      ).wait;

      // Empty lists are a valid answer (nothing added yet): the sections
      // show their own "nothing here" text instead of an error page.
      emit(state.copyWith(
        status: NetworkStatus.success,
        offers: offers,
        provinces: provinces,
        topRestaurants: topRestaurants,
        topHotels: topHotels,
      ));
    } catch (e) {
      emit(state.copyWith(status: NetworkStatus.failure));
    }
  }

  static Future<List<Place>> _optional(Future<List<Place>> request) async {
    try {
      return await request;
    } catch (_) {
      return const [];
    }
  }
}
