class ShiftDetailsResponseEntity {
  final bool status;
  final String message;
  final ShiftResultEntity? result;
  const ShiftDetailsResponseEntity({
    required this.status,
    required this.message,
    required this.result,
  });
}

class ShiftResultEntity {
  final String projectId, userId;
  final int totalShiftMasters;
  final List<ShiftMasterEntity> shiftMasters;
  final double totalRate, totalHrs;
  const ShiftResultEntity({
    required this.projectId,
    required this.userId,
    required this.totalShiftMasters,
    required this.shiftMasters,
    required this.totalRate,
    required this.totalHrs,
  });
}

class ShiftMasterEntity {
  final String shiftMasterId, userId, projectId, rate, dayType;
  final int totalShifts;
  final double totalHrs;
  final List<ShiftDetailEntity> shiftDetails;
  const ShiftMasterEntity({
    required this.shiftMasterId,
    required this.userId,
    required this.projectId,
    required this.rate,
    required this.dayType,
    required this.totalShifts,
    required this.totalHrs,
    required this.shiftDetails,
  });
}

class ShiftDetailEntity {
  final String shiftDetailId, shiftMasterId, userId, projectId;
  final String startTime, endTime, breakTime, unpaidBreakTime, days;
  const ShiftDetailEntity({
    required this.shiftDetailId,
    required this.shiftMasterId,
    required this.userId,
    required this.projectId,
    required this.startTime,
    required this.endTime,
    required this.breakTime,
    required this.unpaidBreakTime,
    required this.days,
  });
}
