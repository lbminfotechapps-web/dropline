import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';

import 'package:dropline/features/projectevent/data/datasource/project_event_remote_datasource.dart';
import 'package:dropline/features/projectevent/data/repositories/project_event_repository_impl.dart';

import 'package:dropline/features/projectevent/domain/repository/project_event_repository.dart';

import 'package:dropline/features/projectevent/domain/usecases/get_event_category_usecase.dart';
import 'package:dropline/features/projectevent/domain/usecases/submit_event_category_usecase.dart';
import 'package:dropline/features/projectevent/domain/usecases/submit_event_data_usecase.dart';

import 'package:dropline/features/projectevent/presentation/bloc/project_event_bloc.dart';

final sl = GetIt.instance;

Future<void> initProjectEventDi() async {
  // Datasource
  if (!sl.isRegistered<ProjectEventRemoteDatasource>()) {
    sl.registerLazySingleton<ProjectEventRemoteDatasource>(
      () => ProjectEventRemoteDatasourceImpl(
        sl<Dio>(),
      ),
    );
  }

  // Repository
  if (!sl.isRegistered<ProjectEventRepository>()) {
    sl.registerLazySingleton<ProjectEventRepository>(
      () => ProjectEventRepositoryImpl(
        sl<ProjectEventRemoteDatasource>(),
      ),
    );
  }

  // Submit Event Category Usecase
  if (!sl.isRegistered<SubmitEventCategoryUsecase>()) {
    sl.registerLazySingleton<SubmitEventCategoryUsecase>(
      () => SubmitEventCategoryUsecase(
        sl<ProjectEventRepository>(),
      ),
    );
  }

  // Get Event Category Usecase
  if (!sl.isRegistered<GetEventCategoryUsecase>()) {
    sl.registerLazySingleton<GetEventCategoryUsecase>(
      () => GetEventCategoryUsecase(
        sl<ProjectEventRepository>(),
      ),
    );
  }

  // Submit Event Data Usecase
  if (!sl.isRegistered<SubmitEventDataUsecase>()) {
    sl.registerLazySingleton<SubmitEventDataUsecase>(
      () => SubmitEventDataUsecase(
        sl<ProjectEventRepository>(),
      ),
    );
  }

  // Project Event Bloc
  if (!sl.isRegistered<ProjectEventBloc>()) {
    sl.registerFactory<ProjectEventBloc>(
      () => ProjectEventBloc(
        submitEventCategoryUsecase:
            sl<SubmitEventCategoryUsecase>(),

        getEventCategoryUsecase:
            sl<GetEventCategoryUsecase>(),

        submitEventDataUsecase:
            sl<SubmitEventDataUsecase>(),
      ),
    );
  }
}