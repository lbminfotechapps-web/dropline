import '../entities/profile_option.dart';
import '../entities/profile_update.dart';

abstract class ProfileRepository {
  Future<List<ProfileOption>> getCountries({String countryName = ''});
  Future<List<ProfileOption>> getJobTrades();
  Future<String> updateProfile(ProfileUpdate update);
}
