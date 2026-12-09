import 'package:equatable/equatable.dart';

abstract class Areaevent extends Equatable {
  const Areaevent();

  @override
  List<Object?> get props => [];
}

class StoreAreaEvent extends Areaevent {
  final Map<String, dynamic> jsonData;

  const StoreAreaEvent({required this.jsonData});

  @override
  List<Object?> get props => [jsonData];
}
