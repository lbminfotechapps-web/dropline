import 'package:dropline/features/areas/data/areadatasource.dart';
import 'package:dropline/features/areas/domain/repository/arearepository.dart';

class AreaRepositoryImp implements AreaRepository {
  final Areadatasource areadatasource;

  AreaRepositoryImp(this.areadatasource);

  @override
  Future<void> storeAreaData(Map<String, dynamic> jsonData) {
    return areadatasource.storeAreaData(jsonData);
  }
}
