import 'package:dropline/core/session/session_verification_service.dart';
import 'package:dio/dio.dart';
import 'package:dropline/features/event/data/repositories/remote_time_slot_records_repository.dart';
import 'package:dropline/features/event/domain/repositories/time_slot_records_repository.dart';
import 'package:dropline/features/event/domain/usecases/load_time_slot_records.dart';
import 'package:dropline/features/event/data/datasources/category_events_remote_datasource.dart';
import 'package:dropline/features/event/data/datasources/project_area_remote_datasource.dart';
import 'package:dropline/features/event/data/repositories/event_options_repository_impl.dart';
import 'package:dropline/features/event/domain/repositories/event_options_repository.dart';
import 'package:dropline/features/event/domain/usecases/load_event_options.dart';
import 'package:dropline/core/api_constant/dio_client.dart';
import 'package:dropline/core/di/area_di.dart';
import 'package:dropline/core/di/dashboard_di.dart';
import 'package:dropline/core/di/login_di.dart';
import 'package:dropline/core/di/project_list_di.dart';
import 'package:dropline/core/di/profile_di.dart';
import 'package:dropline/core/di/sub_company_di.dart';
import 'package:dropline/core/secure_storage/secure_storage.dart';
import 'package:dropline/features/event/data/datasources/location_draft_local_data_source.dart';
import 'package:dropline/features/event/data/repositories/remote_event_submission_repository.dart';
import 'package:dropline/features/event/data/services/event_submission_preview_service.dart';
import 'package:dropline/features/event/domain/repositories/location_repository_factory.dart';
import 'package:dropline/features/event/domain/repositories/location_selection_repository.dart';
import 'package:dropline/features/event/domain/repositories/event_submission_repository.dart';
import 'package:dropline/features/event/domain/usecases/save_event_usecase.dart';
import 'package:dropline/core/di/new_project_di.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:dropline/features/myMoney/data/datasource/mymoneydatasource.dart';
import 'package:dropline/features/myMoney/data/datasource/myworkmoneyrepoimp.dart';
import 'package:dropline/features/myMoney/domain/repository/myworkmoneyrepo.dart';
import 'package:dropline/features/myMoney/domain/usecase/myworkmoneyusecase.dart';
import 'package:dropline/features/myMoney/presentation/bloc/myworkbloc.dart';

final sl = GetIt.instance;

Future<void> initGlobalDi() async {
  sl.registerLazySingleton<SessionVerificationService>(
    () => SessionVerificationService(sl<Dio>(), sl<SecureStorage>()),
  );
  sl.registerLazySingleton<Dio>(() => DioClient().client);
  sl.registerLazySingleton<Mymoneydatasource>(() => Mymoneydatasource(DioClient()));
  sl.registerLazySingleton<Myworkmoneyrepo>(() => Myworkmoneyrepoimp(sl<Mymoneydatasource>()));
  sl.registerLazySingleton<Myworkmoneyusecase>(() => Myworkmoneyusecase(myworkmoneyrepo: sl<Myworkmoneyrepo>()));
  sl.registerFactory<Myworkbloc>(() => Myworkbloc(myworkmoneyusecase: sl<Myworkmoneyusecase>()));
  sl.registerLazySingleton<TimeSlotRecordsRepository>(
    () => RemoteTimeSlotRecordsRepository(sl<Dio>()),
  );
  sl.registerLazySingleton(
    () => LoadTimeSlotRecords(sl<TimeSlotRecordsRepository>()),
  );
  sl.registerLazySingleton<EventOptionsRepository>(
    () => EventOptionsRepositoryImpl(
      ProjectAreaRemoteDataSource(sl<Dio>()),
      CategoryEventsRemoteDataSource(sl<Dio>()),
    ),
  );
  sl.registerLazySingleton(
    () => LoadEventOptions(sl<EventOptionsRepository>()),
  );
  sl.registerLazySingleton<FlutterSecureStorage>(
    () => const FlutterSecureStorage(),
  );
  sl.registerLazySingleton<SecureStorage>(
    () => SecureStorage(sl<FlutterSecureStorage>()),
  );
  sl.registerLazySingleton<EventSubmissionRepository>(
    () => RemoteEventSubmissionRepository(sl<Dio>()),
  );
  sl.registerLazySingleton(
    () => SaveEventUsecase(sl<EventSubmissionRepository>()),
  );

  if (!sl.isRegistered<LocationDraftLocalDataSource>()) {
    sl.registerLazySingleton<LocationDraftLocalDataSource>(
      () => LocationDraftLocalDataSource(),
    );
  }

  if (!sl.isRegistered<LocationRepositoryFactory>()) {
    sl.registerLazySingleton<LocationRepositoryFactory>(
      () => LocationRepositoryFactory(sl<LocationDraftLocalDataSource>()),
    );
  }

  if (!sl.isRegistered<LocationSelectionRepository>()) {
    sl.registerLazySingleton<LocationSelectionRepository>(
      () => LocationSelectionRepository(sl<LocationDraftLocalDataSource>()),
    );
  }

  if (!sl.isRegistered<EventSubmissionPreviewService>()) {
    sl.registerLazySingleton<EventSubmissionPreviewService>(
      () => EventSubmissionPreviewService(),
    );
  }
  initLoginDi(sl);
  initProfileDi(sl);
  initNewProjectDi(sl);
  await initProjectDi(sl);
  await initDashboardDi(sl);
  await initSubCompanyDi(sl);
  await initAreaDi(sl);
}
