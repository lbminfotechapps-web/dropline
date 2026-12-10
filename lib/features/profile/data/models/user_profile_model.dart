import 'package:dropline/features/certificate/data/certificate_model.dart';

import '../../domain/entities/user_profile.dart';

class UserProfileModel {
  static UserProfile fromJson(Map<String, dynamic> json) {
    String field(String key) => json[key]?.toString().trim() ?? '';

    final certificates = json['certificate'];
    if (certificates != null && certificates is! List) {
      throw const FormatException('Invalid profile certificates.');
    }
    return UserProfile(
      name: field('fld_name'),
      country: field('fld_country_name'),
      email: field('fld_email'),
      userType: field('fld_user_type'),
      phone: field('fld_mobile_no'),
      company: field('fld_company_name'),
      companyId: field('fld_company_id'),
      address: [
        field('fld_address_line_1'),
        field('fld_address_line_2'),
        field('fld_town_city'),
        field('fld_state_country_region'),
        field('fld_postcode_zipcode'),
        field('fld_address_country_name'),
      ].where((part) => part.isNotEmpty).join(', '),
      kinName: field('fld_kin_name'),
      kinRelationship: field('fld_kin_relationship'),
      kinPhone: field('fld_kin_phone_number'),
      jobTrade: field('fld_job_trade'),
      language: field('fld_language'),
      healthSupport: (json['fld_health_support'] ?? json['health_support'])
          ?.toString()
          .trim(),
      certificates: [
        for (final item in (certificates as List? ?? const []))
          CertificateModel.fromJson(Map<String, dynamic>.from(item as Map)),
      ],
    );
  }
}
