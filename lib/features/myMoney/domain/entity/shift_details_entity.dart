class ShiftDetailsResponseEntity {
  final bool status;
  final String message;
  final List<ShiftResultEntity> result;

  const ShiftDetailsResponseEntity({
    required this.status,
    required this.message,
    required this.result,
  });
}

class ShiftResultEntity {
  final String inpunchId;
  final String projectId;
  final String userId;
  final String date;
  final String day;
  final String inpunchTime;
  final String outpunchTime;
  final int totalShifts;

  /// Time in HH:mm format, for example: "00:18".
  final String totalHrs;

  /// Time in HH:mm format, for example: "00:08".
  final String paidTime;

  final List<ShiftDetailEntity> shiftDetails;

  const ShiftResultEntity({
    required this.inpunchId,
    required this.projectId,
    required this.userId,
    required this.date,
    required this.day,
    required this.inpunchTime,
    required this.outpunchTime,
    required this.totalShifts,
    required this.totalHrs,
    required this.paidTime,
    required this.shiftDetails,
  });
}

class ShiftDetailEntity {
  final String shiftDetailId;
  final String shiftMasterId;
  final String userId;
  final String projectId;
  final String startTime;
  final String endTime;
  final String breakTime;
  final String unpaidBreakTime;
  final String days;
  final String rate;
  final String name;
  final String projectName;

  /// Time in HH:mm format.
  final String totalHrs;

  /// Time in HH:mm format.
  final String paidTime;

  final String timeWiseRate;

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
    required this.rate,
    required this.name,
    required this.projectName,
    required this.totalHrs,
    required this.paidTime,
    required this.timeWiseRate,
  });
}
