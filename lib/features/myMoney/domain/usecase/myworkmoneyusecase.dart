import 'package:dropline/features/myMoney/data/model/shift_details_model.dart';
import 'package:dropline/features/myMoney/domain/entity/shift_details_entity.dart';
import 'package:dropline/features/myMoney/domain/repository/myworkmoneyrepo.dart';

class Myworkmoneyusecase {
  final Myworkmoneyrepo myworkmoneyrepo;

  Myworkmoneyusecase({required this.myworkmoneyrepo});

  Future<void> storeShiftData(Map<String, dynamic> jsonData) async {
    return await myworkmoneyrepo.storeShiftData(jsonData);
  }

  Future<ShiftDetailsResponseEntity> getShiftDetails(
    String userId,
    String projectId,
    String type,
    String fromDate,
    String toDate,
  ) {
    return myworkmoneyrepo.getShiftDetails(
      userId,
      projectId,
      type,
      fromDate,
      toDate,
    );
  }
}
