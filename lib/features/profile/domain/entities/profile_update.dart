import 'profile_details.dart';

class ProfileUpdate {
  const ProfileUpdate({
    required this.userId,
    required this.details,
    required this.countryId,
    required this.kinName,
    required this.kinRelationship,
    required this.kinPhoneNumber,
    required this.jobTradeId,
    this.healthSupport = '',
  });

  final String userId;
  final ProfileDetails details;
  final String countryId;
  final String kinName;
  final String kinRelationship;
  final String kinPhoneNumber;
  final String jobTradeId;
  final String healthSupport;
}
