import 'package:equatable/equatable.dart';

abstract class Myworkevent extends Equatable {
  const Myworkevent();

  @override
  List<Object?> get props => [];
}

class StoreMyWorkEvent extends Myworkevent {
  final Map<String, dynamic> jsonData;

  const StoreMyWorkEvent({required this.jsonData});

  @override
  List<Object?> get props => [jsonData];
}

class GetShiftEvent extends Myworkevent {
  final String userId;
  final String projectId;
  final String fromDate;
  final String toDate;
final   String type;
  const GetShiftEvent(this.userId, this.projectId, this.fromDate, this.toDate, this.type);


  @override
  List<Object?> get props => [userId, projectId, fromDate, toDate, type];
}

class GetAllProjectShiftsEvent extends Myworkevent {
  final String userId;
  final List<String> projectIds;
  final String fromDate;
  final String toDate;

  const GetAllProjectShiftsEvent(this.userId, this.projectIds, this.fromDate, this.toDate);

  @override
  List<Object?> get props => [userId, projectIds, fromDate, toDate];
}
