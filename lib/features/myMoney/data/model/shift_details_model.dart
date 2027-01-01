import 'package:dropline/features/myMoney/domain/entity/shift_details_entity.dart';

class ShiftDetailsResponseModel extends ShiftDetailsResponseEntity {
  const ShiftDetailsResponseModel({
    required super.status,
    required super.message,
    required super.result,
  });

  factory ShiftDetailsResponseModel.fromJson(Map<String, dynamic> json) {
    return ShiftDetailsResponseModel(
      status: json['status'] == true,
      message: _asString(json['message']),
      result: _asMapList(
        json['result'],
      ).map(ShiftResultModel.fromJson).toList(),
    );
  }
}

class ShiftResultModel extends ShiftResultEntity {
  const ShiftResultModel({
    required super.inpunchId,
    required super.projectId,
    required super.userId,
    required super.date,
    required super.day,
    required super.inpunchTime,
    required super.outpunchTime,
    required super.totalShifts,
    required super.totalHrs,
    required super.paidTime,
    required super.shiftDetails,
  });

  factory ShiftResultModel.fromJson(Map<String, dynamic> json) {
    return ShiftResultModel(
      inpunchId: _asString(json['inpunch_id']),
      projectId: _asString(json['project_id']),
      userId: _asString(json['user_id']),
      date: _asString(json['date']),
      day: _asString(json['day']),
      inpunchTime: _asString(json['inpunch_time']),
      outpunchTime: _asString(json['outpunch_time']),
      totalShifts: _asInt(json['total_shifts']),
      totalHrs: _asString(json['total_hrs']),
      paidTime: _asString(json['paid_time']),
      shiftDetails: _asMapList(
        json['shift_details'],
      ).map(ShiftDetailModel.fromJson).toList(),
    );
  }
}

class ShiftDetailModel extends ShiftDetailEntity {
  const ShiftDetailModel({
    required super.shiftDetailId,
    required super.shiftMasterId,
    required super.userId,
    required super.projectId,
    required super.startTime,
    required super.endTime,
    required super.breakTime,
    required super.unpaidBreakTime,
    required super.days,
    required super.rate,
    required super.name,
    required super.projectName,
    required super.totalHrs,
    required super.paidTime,
    required super.timeWiseRate,
  });

  factory ShiftDetailModel.fromJson(Map<String, dynamic> json) {
    return ShiftDetailModel(
      shiftDetailId: _asString(json['fld_proj_shift_det_id']),
      shiftMasterId: _asString(json['shift_master_id']),
      userId: _asString(json['user_id']),
      projectId: _asString(json['project_id']),
      startTime: _asString(json['start_time']),
      endTime: _asString(json['end_time']),
      breakTime: _asString(json['break_time']),
      unpaidBreakTime: _asString(json['unpaid_break_time']),
      days: _asString(json['days']),
      rate: _asString(json['fld_rate']),
      name: _asString(json['fld_name']),
      projectName: _asString(json['fld_project_name']),
      totalHrs: _asString(json['total_hrs']),
      paidTime: _asString(json['paid_time']),
      timeWiseRate: _asString(json['rate_time_wise']),
    );
  }
}

/// Converts values such as 15, "15", and null to a String.
String _asString(dynamic value) {
  return value?.toString() ?? '';
}

/// Converts values such as 2 and "2" to an int.
int _asInt(dynamic value) {
  if (value is int) return value;
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

/// Returns a list of JSON objects, or an empty list if the value is not a list.
List<Map<String, dynamic>> _asMapList(dynamic value) {
  if (value is! List) return [];

  return value.whereType<Map<String, dynamic>>().toList();
}
