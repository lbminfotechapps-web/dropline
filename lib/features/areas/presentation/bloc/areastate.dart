import 'package:equatable/equatable.dart';

enum Areastatus { initial, loading, success, failure }

class Areastate extends Equatable {
  final Areastatus status;
  final String? errorMessage;

  const Areastate({this.status = Areastatus.initial, this.errorMessage});

  Areastate copyWith({Areastatus? status, String? errorMessage}) {
    return Areastate(status: status ?? this.status, errorMessage: errorMessage);
  }

  @override
  List<Object?> get props => [status, errorMessage];
}
