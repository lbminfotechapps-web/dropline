import 'package:dropline/features/areas/data/areadatasource.dart';
import 'package:dropline/features/areas/domain/repository/arearepository.dart';

class AreaRepositoryImp implements AreaRepository {
  final Areadatasource areadatasource;

  AreaRepositoryImp(this.areadatasource);

  @override
  Future<void> storeAreaData(Map<String, dynamic> jsonData) {
    return areadatasource.storeAreaData(jsonData);
  }

  @override
  Future<void> updateMainArea(Map<String, dynamic> jsonData) {
    return areadatasource.updateMainArea(jsonData);
  }

  @override
  Future<void> updateSubArea(Map<String, dynamic> jsonData) {
    return areadatasource.updateSubArea(jsonData);
  }

  @override
  Future<void> updateSmallerArea(Map<String, dynamic> jsonData) {
    return areadatasource.updateSmallerArea(jsonData);
  }

  @override
  Future<void> updateSmallesttArea(Map<String, dynamic> jsonData) {
    return areadatasource.updateSmallesttArea(jsonData);
  }

  @override
  Future<void> deleteMainArea(Map<String, dynamic> jsonData) {
    return areadatasource.deleteMainArea(jsonData);
  }

  @override
  Future<void> deleteSmallerArea(Map<String, dynamic> jsonData) {
    return areadatasource.deleteSmallerArea(jsonData);
  }

  @override
  Future<void> deleteSmallesttArea(Map<String, dynamic> jsonData) {
    return areadatasource.deleteSmallesttArea(jsonData);
  }

  @override
  Future<void> deleteSubArea(Map<String, dynamic> jsonData) {
    return areadatasource.deleteSubArea(jsonData);
  }
}
