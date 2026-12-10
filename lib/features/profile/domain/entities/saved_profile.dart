import 'profile_update.dart';

class SavedProfile {
  const SavedProfile({
    required this.update,
    required this.countryName,
    required this.jobTradeName,
    required this.addressCountryName,
  });

  final ProfileUpdate update;
  final String countryName;
  final String jobTradeName;
  final String addressCountryName;
}
