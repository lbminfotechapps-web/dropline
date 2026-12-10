import '../../domain/entities/profile_option.dart';
import '../../domain/entities/profile_update.dart';
import '../../domain/entities/user_profile.dart';
import '../../domain/repositories/profile_repository.dart';
import '../datasources/profile_remote_data_source.dart';
import '../models/profile_update_model.dart';
import '../models/user_profile_model.dart';

class ProfileRepositoryImpl implements ProfileRepository {
  const ProfileRepositoryImpl(this._remote);

  final ProfileRemoteDataSource _remote;

  @override
  Future<UserProfile> getUserProfile(String userId) async =>
      UserProfileModel.fromJson(await _remote.getUserProfile(userId));

  @override
  Future<List<ProfileOption>> getCountries({String countryName = ''}) async =>
      _options(
        await _remote.getCountries(countryName.trim()),
        'fld_country_id',
        'fld_country_name',
      );

  @override
  Future<List<ProfileOption>> getJobTrades() async => _options(
    await _remote.getJobTrades(),
    'fld_job_trade_id',
    'fld_job_trade',
  );

  List<ProfileOption> _options(
    List<dynamic> rows,
    String idKey,
    String nameKey,
  ) {
    final options = <String, ProfileOption>{};
    for (final row in rows) {
      if (row is! Map) {
        throw const FormatException('Invalid profile option.');
      }
      final id = row[idKey]?.toString().trim() ?? '';
      final name = row[nameKey]?.toString().trim() ?? '';
      if (id.isEmpty || name.isEmpty) {
        throw const FormatException('Missing profile option ID or name.');
      }
      options[id] = ProfileOption(id: id, name: name);
    }
    return options.values.toList(growable: false);
  }

  @override
  Future<String> updateProfile(ProfileUpdate update) =>
      _remote.updateProfile(ProfileUpdateModel.toFields(update));
}
