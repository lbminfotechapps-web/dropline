

import 'package:dropline/features/myMoney/domain/entity/shift_details_entity.dart';

class ShiftDetailsResponseModel extends ShiftDetailsResponseEntity {
  const ShiftDetailsResponseModel({
    required super.status,
    required super.message,
    required super.result,
  });

  factory ShiftDetailsResponseModel.fromJson(Map<String, dynamic> json) {
    final resultJson = json['result'];

    return ShiftDetailsResponseModel(
      status: json['status'] == true,
      message: _asString(json['message']),
      result: resultJson is Map<String, dynamic>
          ? ShiftResultModel.fromJson(resultJson)
          : null,
    );
  }
}

class ShiftResultModel extends ShiftResultEntity {
  const ShiftResultModel({
    required super.projectId,
    required super.userId,
    required super.totalShiftMasters,
    required super.shiftMasters,
    required super.totalRate,
    required super.totalHrs,
  });

  factory ShiftResultModel.fromJson(Map<String, dynamic> json) {
    return ShiftResultModel(
      projectId: _asString(json['project_id']),
      userId: _asString(json['user_id']),
      totalShiftMasters: _asInt(json['total_shift_masters']),
      shiftMasters: _asMapList(json['shift_masters'])
          .map(ShiftMasterModel.fromJson)
          .toList(),
      totalRate: _asDouble(json['total_rate']),
      totalHrs: _asDouble(json['total_hrs']),
    );
  }
}

class ShiftMasterModel extends ShiftMasterEntity {
  const ShiftMasterModel({
    required super.shiftMasterId,
    required super.userId,
    required super.projectId,
    required super.rate,
    required super.dayType,
    required super.totalShifts,
    required super.totalHrs,
    required super.shiftDetails,
  });

  factory ShiftMasterModel.fromJson(Map<String, dynamic> json) {
    return ShiftMasterModel(
      shiftMasterId: _asString(json['fld_proj_shift_master_id']),
      userId: _asString(json['user_id']),
      projectId: _asString(json['project_id']),
      rate: _asString(json['rate']),
      dayType: _asString(json['day_type']),
      totalShifts: _asInt(json['total_shifts']),
      totalHrs: _asDouble(json['total_hrs']),
      shiftDetails: _asMapList(json['shift_details'])
          .map(ShiftDetailModel.fromJson)
          .toList(),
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
    );
  }
}

// Handles values such as 15, "15", and null.
String _asString(dynamic value) {
  return value?.toString() ?? '';
}

// Handles values such as 2, "2", and null.
int _asInt(dynamic value) {
  if (value is int) return value;
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

// Handles values such as 9, 17.5, "26.5", and null.
double _asDouble(dynamic value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? 0.0;
}

List<Map<String, dynamic>> _asMapList(dynamic value) {
  if (value is! List) return [];

  return value
      .whereType<Map<String, dynamic>>()
      .toList();
}