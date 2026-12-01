class EarningModel {
  final DateTime date;
  final String project;
  final String startTime;
  final String finishTime;

  final double workingHours;
  final double payableHours;
  final double rate;
  final double amount;

  final int breakMinutes;
  final int unpaidBreakMinutes;

  final String rateType;

  const EarningModel({
    required this.date,
    required this.project,
    required this.startTime,
    required this.finishTime,
    required this.workingHours,
    required this.payableHours,
    required this.rate,
    required this.amount,
    required this.breakMinutes,
    required this.unpaidBreakMinutes,
    required this.rateType,
  });
}