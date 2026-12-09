import 'package:dropline/features/areas/domain/repository/arearepository.dart';

class Areausecase {
  final AreaRepository repository;

  Areausecase({required this.repository});

  Future<void> storeAreaData(Map<String, dynamic> jsonData) async {
    return await repository.storeAreaData(jsonData);
  }
}
