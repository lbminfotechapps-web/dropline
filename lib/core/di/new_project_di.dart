import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';

import 'package:dropline/features/newproject/data/datasource/project_datasource.dart';
import 'package:dropline/features/newproject/data/repository/project_repo_impl.dart';
import 'package:dropline/features/newproject/domain/repository/project_repo.dart';
import 'package:dropline/features/newproject/domain/usecase/submit_project_usecase.dart';

void initNewProjectDi(GetIt sl) {
  sl.registerLazySingleton(() => ProjectDatasource(sl<Dio>()));
  sl.registerLazySingleton<ProjectRepo>(
    () => ProjectRepoImpl(sl<ProjectDatasource>()),
  );
  sl.registerLazySingleton(() => SubmitProjectUsecase(sl<ProjectRepo>()));
}
