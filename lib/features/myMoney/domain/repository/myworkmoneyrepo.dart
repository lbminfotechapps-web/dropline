import 'package:dropline/features/myMoney/data/model/shift_details_model.dart';
import 'package:dropline/features/myMoney/domain/entity/shift_details_entity.dart';

abstract class Myworkmoneyrepo {
  Future<void> storeShiftData(Map<String, dynamic> jsonData);
  Future<ShiftDetailsResponseEntity> getShiftDetails(  String userId,
    String projectId,
    String type,
    String fromDate,
    String toDate,);
  
}
