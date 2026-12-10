import 'package:dropline/features/myMoney/data/model/shift_details_model.dart';

abstract class Myworkmoneyrepo {
  Future<void> storeShiftData(Map<String, dynamic> jsonData);
  Future<ShiftDetailsResponseModel> getShiftDetails(  String userId,
    String projectId,
    String type,
    String fromDate,
    String toDate,);
  
}
