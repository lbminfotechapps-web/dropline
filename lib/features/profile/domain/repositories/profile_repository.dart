import '../entities/profile_option.dart';
import '../entities/profile_update.dart';
import '../entities/user_profile.dart';

abstract class ProfileRepository {
  Future<UserProfile> getUserProfile(String userId);
  Future<List<ProfileOption>> getCountries({String countryName = ''});
  Future<List<ProfileOption>> getJobTrades();
  Future<String> updateProfile(ProfileUpdate update);
}
