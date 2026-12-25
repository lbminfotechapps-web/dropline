import 'package:dropline/features/areas/domain/repository/arearepository.dart';

class Areausecase {
  final AreaRepository repository;

  Areausecase({required this.repository});

  Future<void> storeAreaData(Map<String, dynamic> jsonData) async {
    return await repository.storeAreaData(jsonData);
  }

  Future<void> updateMainArea(Map<String, dynamic> jsonData) {
    return repository.updateMainArea(jsonData);
  }

  Future<void> updateSubArea(Map<String, dynamic> jsonData) {
    return repository.updateSubArea(jsonData);
  }

  Future<void> updateSmallerArea(Map<String, dynamic> jsonData) {
    return repository.updateSmallerArea(jsonData);
  }

  Future<void> updateSmallesttArea(Map<String, dynamic> jsonData) {
    return repository.updateSmallesttArea(jsonData);
  }

  Future<void> deleteMainArea(Map<String, dynamic> jsonData) {
    return repository.deleteMainArea(jsonData);
  }

  Future<void> deleteSmallerArea(Map<String, dynamic> jsonData) {
    return repository.deleteSmallerArea(jsonData);
  }

  Future<void> deleteSmallesttArea(Map<String, dynamic> jsonData) {
    return repository.deleteSmallesttArea(jsonData);
  }

  Future<void> deleteSubArea(Map<String, dynamic> jsonData) {
    return repository.deleteSubArea(jsonData);
  }
}
