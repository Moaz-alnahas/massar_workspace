import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:massar/app/core/network/network_status.dart';
import 'package:massar/app/screens/city/bloc/cities_event.dart';
import 'package:massar/app/screens/city/bloc/cities_state.dart';
import 'package:massar/app/screens/city/core/cities_rep.dart';

class CitiesBloc extends Bloc<CitiesEvent, CitiesState> {
  final CitiesRepository citiesRepository;

  CitiesBloc({required this.citiesRepository}) : super(const CitiesState()) {
    on<LoadProvinceDetailsEvent>(loadProvinceDetailsEvent);
  }

  Future<void> loadProvinceDetailsEvent(
    LoadProvinceDetailsEvent event,
    Emitter<CitiesState> emit,
  ) async {
    emit(state.copyWith(status: NetworkStatus.inProgress));

    try {
      final province = await citiesRepository.getProvinceById(event.provinceId);

      if (province != null) {
        emit(state.copyWith(
          status: NetworkStatus.success,
          citiesData: province,
        ));
      } else {
        emit(state.copyWith(
          status: NetworkStatus.failure,
          errorMessage: 'Province not found',
        ));
      }
    } catch (e) {
      emit(state.copyWith(
        status: NetworkStatus.failure,
        errorMessage: e.toString(),
      ));
    }
  }
}
