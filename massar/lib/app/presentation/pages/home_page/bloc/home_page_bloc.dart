import 'package:bloc/bloc.dart';
import 'package:massar/app/presentation/pages/home_page/bloc/home_page_event.dart';
import 'package:massar/app/presentation/pages/home_page/bloc/home_page_state.dart';
import 'package:massar/app/presentation/pages/home_page/core/offers_repo.dart';


class HomePageBloc extends Bloc<HomePageEvent, HomePageState> {
  final OfferRepository repository;

  HomePageBloc({required this.repository}) : super(HomePageInitial()) {
    on<LoadOffersEvent>((event, emit) async {
      emit(HomePageLoading());
      try {
        final offers = await repository.getOffers();
        emit(HomePageLoaded(offers));
      } catch (e) {
        emit(HomePageError(e.toString()));
      }
    });
  }
}
