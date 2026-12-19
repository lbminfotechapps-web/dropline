import '../../domain/entities/profile_details.dart';
import '../../domain/entities/profile_update.dart';

class ProfileUpdateModel {
  static Map<String, String> toFields(ProfileUpdate update) {
    final details = update.details;
    return {
      'login_user_id': update.userId,
      'full_name': details.fullName,
      'contact_number': details.contactNumber,
      'countrycode': details.countrycode,
      'email': details.email,
      'user_tpye': details.userType,
      'language_id': details.languageId,
      'country_id': update.countryId,
      'address_line_1': details.addressLine1,
      'address_line_2': details.addressLine2,
      'town_city': details.townCity,
      'state_country_region': details.stateCountryRegion,
      'postcode_zipcode': details.postcodeZipcode,
      'address_country_id': details.addressCountryId,
      'kin_name': update.kinName,
      'kin_relationship': update.kinRelationship,
      'kin_phone_number': update.kinPhoneNumber,
      'job_trade_id': update.jobTradeId,
      if (update.healthSupport.isNotEmpty)
        'health_support': update.healthSupport,
    };
  }

  static ProfileUpdate fromFields(Map<String, dynamic> fields) {
    String value(String key) => fields[key]?.toString() ?? '';
    return ProfileUpdate(
      userId: value('login_user_id'),
      details: ProfileDetails(
        fullName: value('full_name'),
        contactNumber: value('contact_number'),
        countrycode: value('countrycode'),
        email: value('email'),
        userType: value('user_tpye'),
        languageId: value('language_id'),
        addressLine1: value('address_line_1'),
        addressLine2: value('address_line_2'),
        townCity: value('town_city'),
        stateCountryRegion: value('state_country_region'),
        postcodeZipcode: value('postcode_zipcode'),
        addressCountryId: value('address_country_id'),
        photoPath: value('photo_path'),
      ),
      countryId: value('country_id'),
      kinName: value('kin_name'),
      kinRelationship: value('kin_relationship'),
      kinPhoneNumber: value('kin_phone_number'),
      jobTradeId: value('job_trade_id'),
      healthSupport: value('health_support'),
    );
  }
}
