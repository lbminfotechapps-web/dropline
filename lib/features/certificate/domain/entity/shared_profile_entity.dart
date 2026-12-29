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
  final String shareFromEmpName;
  final String shareFromMobileNo;

  final String shareToId;
  final String shareToEmpName;
  final String shareToMobileNo;

  // Kept for compatibility with the previous API response.
  final String shareEmpName;

  final String name;
  final String mobileNo;
  final String countryName;
  final String email;
  final String userType;

  final String addressLine1;
  final String addressLine2;
  final String townCity;
  final String stateCountryRegion;
  final String postcodeZipcode;
  final String addressCountryName;

  final String kinName;
  final String kinRelationship;
  final String kinPhoneNumber;

  final String jobTrade;
  final String language;
  final String healthSupport;

  // Sharing permissions from the previous API response.
  // If unavailable in the new response, these will be empty strings.
  final String isNameShare;
  final String isJobTradeShare;
  final String isMobileNoShare;
  final String isEmailShare;
  final String isNextKinShare;
  final String isMedicalInfoShare;
  final String addressShare;

  final List<CertificateResponseEntity> certificateDetails;

  const SharedProfileEntity({
    required this.sharedProfileId,

    required this.shareFromId,
    required this.shareFromEmpName,
    required this.shareFromMobileNo,

    required this.shareToId,
    required this.shareToEmpName,
    required this.shareToMobileNo,

    required this.shareEmpName,

    required this.name,
    required this.mobileNo,
    required this.countryName,
    required this.email,
    required this.userType,

    required this.addressLine1,
    required this.addressLine2,
    required this.townCity,
    required this.stateCountryRegion,
    required this.postcodeZipcode,
    required this.addressCountryName,

    required this.kinName,
    required this.kinRelationship,
    required this.kinPhoneNumber,

    required this.jobTrade,
    required this.language,
    required this.healthSupport,

    required this.isNameShare,
    required this.isJobTradeShare,
    required this.isMobileNoShare,
    required this.isEmailShare,
    required this.isNextKinShare,
    required this.isMedicalInfoShare,
    required this.addressShare,

    required this.certificateDetails,
  });
}

class CertificateResponseEntity {
  final String certificateId;
  final String certificateName;
  final String certificateFile;

  const CertificateResponseEntity({
    required this.certificateId,
    required this.certificateName,
    required this.certificateFile,
  });
}