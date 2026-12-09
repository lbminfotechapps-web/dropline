import 'package:dropline/core/api_constant/dio_client.dart';
import 'package:dropline/features/areas/data/areadatasource.dart';
import 'package:dropline/features/areas/data/repositories.dart';
import 'package:dropline/features/areas/domain/repository/arearepository.dart';
import 'package:dropline/features/areas/domain/usecase/areausecase.dart';
import 'package:dropline/features/areas/presentation/bloc/areabloc.dart';
import 'package:get_it/get_it.dart';


Future<void> initAreaDi(GetIt sl) async {
  // DioClient may already be registered by another module.
  if (!sl.isRegistered<DioClient>()) {
    sl.registerLazySingleton<DioClient>(
      () => DioClient(),
    );
  }

  if (!sl.isRegistered<Areadatasource>()) {
    sl.registerLazySingleton<Areadatasource>(
      () => Areadatasource(sl<DioClient>()),
    );
  }

  if (!sl.isRegistered<AreaRepository>()) {
    sl.registerLazySingleton<AreaRepository>(
      () => AreaRepositoryImp(sl<Areadatasource>()),
    );
  }

  if (!sl.isRegistered<Areausecase>()) {
    sl.registerLazySingleton<Areausecase>(
      () => Areausecase(
        repository: sl<AreaRepository>(),
      ),
    );
  }

  if (!sl.isRegistered<Areabloc>()) {
    sl.registerFactory<Areabloc>(
      () => Areabloc(
        areausecase: sl<Areausecase>(),
      ),
    );
  }
}