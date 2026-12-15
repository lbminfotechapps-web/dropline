class SharedProfileResponseEntity {
  final bool status;
  final String message;
  final List<SharedProfileEntity> result;

  const SharedProfileResponseEntity({
    required this.status,
    required this.message,
    required this.result,
  });
}

class SharedProfileEntity {
  final String sharedProfileId;
  final String shareFromId;
  final String mobileNo;
  final String shareToId;
  final String name;
  final String countryName;
  final String email;
  final String userType;
  final String addressLine1;
  final String addressLine2;
  final String townCity;
  final String stateCountryRegion;
  final String postcodeZipcode;
  final String kinName;
  final String kinRelationship;
  final String kinPhoneNumber;
  final String jobTrade;
  final String language;
  final String addressCountryName;
  final String healthSupport;

  const SharedProfileEntity({
    required this.sharedProfileId,
    required this.shareFromId,
    required this.mobileNo,
    required this.shareToId,
    required this.name,
    required this.countryName,
    required this.email,
    required this.userType,
    required this.addressLine1,
    required this.addressLine2,
    required this.townCity,
    required this.stateCountryRegion,
    required this.postcodeZipcode,
    required this.kinName,
    required this.kinRelationship,
    required this.kinPhoneNumber,
    required this.jobTrade,
    required this.language,
    required this.addressCountryName,
    required this.healthSupport,
  });
}