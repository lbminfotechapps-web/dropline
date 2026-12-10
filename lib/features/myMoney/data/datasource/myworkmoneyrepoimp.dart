import 'package:dropline/features/myMoney/data/datasource/mymoneydatasource.dart';
import 'package:dropline/features/myMoney/data/model/shift_details_model.dart';
import 'package:dropline/features/myMoney/domain/repository/myworkmoneyrepo.dart';

class Myworkmoneyrepoimp implements Myworkmoneyrepo {
  final Mymoneydatasource mymoneydatasource;

  Myworkmoneyrepoimp(this.mymoneydatasource);

  @override
  Future<void> storeShiftData(Map<String, dynamic> jsonData) {
    return mymoneydatasource.storeShiftData(jsonData);
  }

  @override
  Future<ShiftDetailsResponseModel> getShiftDetails(
    String userId,
    String projectId,
    String type,
    String fromDate,
    String toDate,
  ) {
    return mymoneydatasource.getShiftDetails(
      userId,
      projectId,
      type,
      fromDate,
      toDate,
    );
  }
}
