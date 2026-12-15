import 'package:equatable/equatable.dart';
import 'package:massar/app/core/network/network_status.dart';
import 'package:massar/app/core/model/models.dart';

class CitiesState extends Equatable {
  final ProvinceData? citiesData;
  final NetworkStatus status;
  final String? errorMessage;

  const CitiesState({
    this.citiesData,
    this.status = NetworkStatus.initial,
    this.errorMessage,
  });

  CitiesState copyWith({
    ProvinceData? citiesData,
    NetworkStatus? status,
    String? errorMessage,
  }) {
    return CitiesState(
      citiesData: citiesData ?? this.citiesData,
      status: status ?? this.status,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  @override
  List<Object?> get props => [citiesData, status, errorMessage];
}
