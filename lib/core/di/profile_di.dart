import 'package:dio/dio.dart';
import 'package:dropline/features/profile/data/datasources/profile_remote_data_source.dart';
import 'package:dropline/features/profile/data/repositories/profile_repository_impl.dart';
import 'package:dropline/features/profile/data/repositories/shared_preferences_profile_cache.dart';
import 'package:dropline/features/profile/domain/repositories/profile_cache.dart';
import 'package:dropline/features/profile/domain/repositories/profile_repository.dart';
import 'package:dropline/features/profile/domain/usecases/get_user_profile.dart';
import 'package:dropline/features/profile/domain/usecases/load_profile_options.dart';
import 'package:dropline/features/profile/domain/usecases/update_user_profile.dart';
import 'package:get_it/get_it.dart';

void initProfileDi(GetIt sl) {
  sl.registerLazySingleton<ProfileRepository>(
    () => ProfileRepositoryImpl(ProfileRemoteDataSource(sl<Dio>())),
  );
  sl.registerLazySingleton(() => GetUserProfile(sl<ProfileRepository>()));
  sl.registerLazySingleton(() => LoadProfileOptions(sl<ProfileRepository>()));
  sl.registerLazySingleton<ProfileCache>(
    () => const SharedPreferencesProfileCache(),
  );
  sl.registerLazySingleton(
    () => UpdateUserProfile(sl<ProfileRepository>(), sl<ProfileCache>()),
  );
}
