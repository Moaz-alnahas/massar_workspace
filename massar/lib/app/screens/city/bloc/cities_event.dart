import 'package:equatable/equatable.dart';

class CitiesEvent extends Equatable {
  const CitiesEvent();

  @override
  List<Object> get props => [];
}

class LoadProvinceDetailsEvent extends CitiesEvent {
  final int provinceId;

  const LoadProvinceDetailsEvent(this.provinceId);

  @override
  List<Object> get props => [provinceId];
}
