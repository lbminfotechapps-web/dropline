import 'package:dropline/features/myMoney/domain/entity/shift_details_entity.dart';
import 'package:equatable/equatable.dart';

enum Myworkstatus { initial, loading, success, failure }

class Myworkstate extends Equatable {
  final Myworkstatus status;
  final String? errorMessage;

  final ShiftDetailsResponseEntity? shiftDetailsResponseEntity;

  const Myworkstate({
    this.status = Myworkstatus.initial,
    this.errorMessage,
    this.shiftDetailsResponseEntity,
  });

  Myworkstate copyWith({
    Myworkstatus? status,
    String? errorMessage,
    final ShiftDetailsResponseEntity? shiftDetailsResponseEntity,
  }) {
    return Myworkstate(
      status: status ?? this.status,
      errorMessage: errorMessage,
      shiftDetailsResponseEntity:
          shiftDetailsResponseEntity ?? this.shiftDetailsResponseEntity,
    );
  }

  @override
  List<Object?> get props => [status, errorMessage, shiftDetailsResponseEntity];
}
