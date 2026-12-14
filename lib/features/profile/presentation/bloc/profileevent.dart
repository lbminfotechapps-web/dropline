import 'package:equatable/equatable.dart';

abstract class Profileevent extends Equatable {
  const Profileevent();

  @override
  List<Object?> get props => [];
}

class GetMyProfileEvent extends Profileevent {
  final String userId;

  const GetMyProfileEvent({required this.userId});

  @override
  List<Object?> get props => [userId];
}
