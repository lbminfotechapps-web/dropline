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
          ? resultJson.map((item) {
              return SharedProfileModel.fromJson(
                Map<String, dynamic>.from(item as Map),
              );
            }).toList()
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
    required super.mobileNo,
    required super.shareToId,
    required super.name,
    required super.countryName,
    required super.email,
    required super.userType,
    required super.addressLine1,
    required super.addressLine2,
    required super.townCity,
    required super.stateCountryRegion,
    required super.postcodeZipcode,
    required super.kinName,
    required super.kinRelationship,
    required super.kinPhoneNumber,
    required super.jobTrade,
    required super.language,
    required super.addressCountryName,
    required super.healthSupport,
  });

  factory SharedProfileModel.fromJson(Map<String, dynamic> json) {
    return SharedProfileModel(
      sharedProfileId: json['fld_shared_profile_id']?.toString() ?? '',
      shareFromId: json['fld_share_from_id']?.toString() ?? '',
      mobileNo: json['fld_mobile_no']?.toString() ?? '',
      shareToId: json['fld_share_to_id']?.toString() ?? '',
      name: json['fld_name']?.toString() ?? '',
      countryName: json['fld_country_name']?.toString() ?? '',
      email: json['fld_email']?.toString() ?? '',
      userType: json['fld_user_type']?.toString() ?? '',
      addressLine1: json['fld_address_line_1']?.toString() ?? '',
      addressLine2: json['fld_address_line_2']?.toString() ?? '',
      townCity: json['fld_town_city']?.toString() ?? '',
      stateCountryRegion:
          json['fld_state_country_region']?.toString() ?? '',
      postcodeZipcode: json['fld_postcode_zipcode']?.toString() ?? '',
      kinName: json['fld_kin_name']?.toString() ?? '',
      kinRelationship: json['fld_kin_relationship']?.toString() ?? '',
      kinPhoneNumber: json['fld_kin_phone_number']?.toString() ?? '',
      jobTrade: json['fld_job_trade']?.toString() ?? '',
      language: json['fld_language']?.toString() ?? '',
      addressCountryName:
          json['fld_address_country_name']?.toString() ?? '',
      healthSupport: json['fld_health_support']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => _sharedProfileToJson(this);
}

Map<String, dynamic> _sharedProfileToJson(SharedProfileEntity profile) {
  return {
    'fld_shared_profile_id': profile.sharedProfileId,
    'fld_share_from_id': profile.shareFromId,
    'fld_mobile_no': profile.mobileNo,
    'fld_share_to_id': profile.shareToId,
    'fld_name': profile.name,
    'fld_country_name': profile.countryName,
    'fld_email': profile.email,
    'fld_user_type': profile.userType,
    'fld_address_line_1': profile.addressLine1,
    'fld_address_line_2': profile.addressLine2,
    'fld_town_city': profile.townCity,
    'fld_state_country_region': profile.stateCountryRegion,
    'fld_postcode_zipcode': profile.postcodeZipcode,
    'fld_kin_name': profile.kinName,
    'fld_kin_relationship': profile.kinRelationship,
    'fld_kin_phone_number': profile.kinPhoneNumber,
    'fld_job_trade': profile.jobTrade,
    'fld_language': profile.language,
    'fld_address_country_name': profile.addressCountryName,
    'fld_health_support': profile.healthSupport,
  };
}