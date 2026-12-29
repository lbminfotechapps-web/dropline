import 'package:dropline/features/certificate/domain/entity/shared_profile_entity.dart';

class SharedProfileResponseModel extends SharedProfileResponseEntity {
  const SharedProfileResponseModel({
    required super.status,
    required super.message,
    required super.result,
  });

  factory SharedProfileResponseModel.fromJson(Map<String, dynamic> json) {
    final resultJson = json['result'];

    return SharedProfileResponseModel(
      status: json['status'] == true,
      message: json['message']?.toString() ?? '',
      result: resultJson is List
          ? resultJson
              .whereType<Map>()
              .map(
                (item) => SharedProfileModel.fromJson(
                  Map<String, dynamic>.from(item),
                ),
              )
              .toList()
          : <SharedProfileModel>[],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'status': status,
      'message': message,
      'result': result.map(_sharedProfileToJson).toList(),
    };
  }
}

class SharedProfileModel extends SharedProfileEntity {
  const SharedProfileModel({
    required super.sharedProfileId,

    required super.shareFromId,
    required super.shareFromEmpName,
    required super.shareFromMobileNo,

    required super.shareToId,
    required super.shareToEmpName,
    required super.shareToMobileNo,

    required super.shareEmpName,

    required super.name,
    required super.mobileNo,
    required super.countryName,
    required super.email,
    required super.userType,

    required super.addressLine1,
    required super.addressLine2,
    required super.townCity,
    required super.stateCountryRegion,
    required super.postcodeZipcode,
    required super.addressCountryName,

    required super.kinName,
    required super.kinRelationship,
    required super.kinPhoneNumber,

    required super.jobTrade,
    required super.language,
    required super.healthSupport,

    required super.isNameShare,
    required super.isJobTradeShare,
    required super.isMobileNoShare,
    required super.isEmailShare,
    required super.isNextKinShare,
    required super.isMedicalInfoShare,
    required super.addressShare,

    required super.certificateDetails,
  });

  factory SharedProfileModel.fromJson(Map<String, dynamic> json) {
    final certificateJson = json['certificate_details'];

    return SharedProfileModel(
      sharedProfileId: json['fld_shared_profile_id']?.toString() ?? '',

      shareFromId: json['fld_share_from_id']?.toString() ?? '',
      shareFromEmpName:
          json['fld_share_from_emp_name']?.toString() ?? '',
      shareFromMobileNo:
          json['fld_share_from_mobile_no']?.toString() ?? '',

      shareToId: json['fld_share_to_id']?.toString() ?? '',
      shareToEmpName: json['fld_share_to_emp_name']?.toString() ?? '',
      shareToMobileNo:
          json['fld_share_to_mobile_no']?.toString() ?? '',

      shareEmpName: json['fld_share_emp_name']?.toString() ?? '',

      name: json['fld_name']?.toString() ?? '',
      mobileNo: json['fld_mobile_no']?.toString() ?? '',
      countryName: json['fld_country_name']?.toString() ?? '',
      email: json['fld_email']?.toString() ?? '',
      userType: json['fld_user_type']?.toString() ?? '',

      addressLine1: json['fld_address_line_1']?.toString() ?? '',
      addressLine2: json['fld_address_line_2']?.toString() ?? '',
      townCity: json['fld_town_city']?.toString() ?? '',
      stateCountryRegion:
          json['fld_state_country_region']?.toString() ?? '',
      postcodeZipcode: json['fld_postcode_zipcode']?.toString() ?? '',
      addressCountryName:
          json['fld_address_country_name']?.toString() ?? '',

      kinName: json['fld_kin_name']?.toString() ?? '',
      kinRelationship: json['fld_kin_relationship']?.toString() ?? '',
      kinPhoneNumber: json['fld_kin_phone_number']?.toString() ?? '',

      jobTrade: json['fld_job_trade']?.toString() ?? '',
      language: json['fld_language']?.toString() ?? '',
      healthSupport: json['fld_health_support']?.toString() ?? '',

      isNameShare: json['fld_is_name_share']?.toString() ?? '',
      isJobTradeShare:
          json['fld_is_job_trade_share']?.toString() ?? '',
      isMobileNoShare:
          json['fld_is_mobile_no_share']?.toString() ?? '',
      isEmailShare: json['fld_is_email_share']?.toString() ?? '',
      isNextKinShare:
          json['fld_is_next_kin_share']?.toString() ?? '',
      isMedicalInfoShare:
          json['fld_is_medical_info_share']?.toString() ?? '',
      addressShare: json['fld_address_share']?.toString() ?? '',

      certificateDetails: certificateJson is List
          ? certificateJson
              .whereType<Map>()
              .map(
                (item) => CertificateReponseModel.fromJson(
                  Map<String, dynamic>.from(item),
                ),
              )
              .toList()
          : <CertificateReponseModel>[],
    );
  }

  Map<String, dynamic> toJson() => _sharedProfileToJson(this);
}

class CertificateReponseModel extends CertificateResponseEntity {
  const CertificateReponseModel({
    required super.certificateId,
    required super.certificateName,
    required super.certificateFile,
  });

  factory CertificateReponseModel.fromJson(Map<String, dynamic> json) {
    return CertificateReponseModel(
      certificateId: json['fld_certificate_id']?.toString() ?? '',
      certificateName: json['fld_certificate_name']?.toString() ?? '',
      certificateFile: json['fld_certificate_file']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => _certificateToJson(this);
}

Map<String, dynamic> _sharedProfileToJson(SharedProfileEntity profile) {
  return {
    'fld_shared_profile_id': profile.sharedProfileId,

    'fld_share_from_id': profile.shareFromId,
    'fld_share_from_emp_name': profile.shareFromEmpName,
    'fld_share_from_mobile_no': profile.shareFromMobileNo,

    'fld_share_to_id': profile.shareToId,
    'fld_share_to_emp_name': profile.shareToEmpName,
    'fld_share_to_mobile_no': profile.shareToMobileNo,

    'fld_share_emp_name': profile.shareEmpName,

    'fld_name': profile.name,
    'fld_mobile_no': profile.mobileNo,
    'fld_country_name': profile.countryName,
    'fld_email': profile.email,
    'fld_user_type': profile.userType,

    'fld_address_line_1': profile.addressLine1,
    'fld_address_line_2': profile.addressLine2,
    'fld_town_city': profile.townCity,
    'fld_state_country_region': profile.stateCountryRegion,
    'fld_postcode_zipcode': profile.postcodeZipcode,
    'fld_address_country_name': profile.addressCountryName,

    'fld_kin_name': profile.kinName,
    'fld_kin_relationship': profile.kinRelationship,
    'fld_kin_phone_number': profile.kinPhoneNumber,

    'fld_job_trade': profile.jobTrade,
    'fld_language': profile.language,
    'fld_health_support': profile.healthSupport,

    'fld_is_name_share': profile.isNameShare,
    'fld_is_job_trade_share': profile.isJobTradeShare,
    'fld_is_mobile_no_share': profile.isMobileNoShare,
    'fld_is_email_share': profile.isEmailShare,
    'fld_is_next_kin_share': profile.isNextKinShare,
    'fld_is_medical_info_share': profile.isMedicalInfoShare,
    'fld_address_share': profile.addressShare,

    'certificate_details': profile.certificateDetails
        .map(_certificateToJson)
        .toList(),
  };
}

Map<String, dynamic> _certificateToJson(
  CertificateResponseEntity certificate,
) {
  return {
    'fld_certificate_id': certificate.certificateId,
    'fld_certificate_name': certificate.certificateName,
    'fld_certificate_file': certificate.certificateFile,
  };
}