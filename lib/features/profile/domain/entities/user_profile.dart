import 'package:dropline/features/certificate/domain/entity/certificate_entity.dart';

class UserProfile {
  const UserProfile({
    required this.name,
    required this.country,
    required this.email,
    required this.userType,
    required this.phone,
    required this.company,
    required this.companyId,
    required this.address,
    required this.kinName,
    required this.kinRelationship,
    required this.kinPhone,
    required this.jobTrade,
    required this.language,
    required this.certificates,
    this.healthSupport,
    this.countryId,
    this.countrycode,
    this.jobTradeId,
    this.languageId,
    this.addressLine1,
    this.addressLine2,
    this.townCity,
    this.region,
    this.postcode,
    this.addressCountryId,
    this.addressCountryName,
  });

  final String name;
  final String country;
  final String email;
  final String userType;
  final String phone;
  final String company;
  final String companyId;
  final String address;
  final String kinName;
  final String kinRelationship;
  final String kinPhone;
  final String jobTrade;
  final String language;
  final List<CertificateEntity> certificates;
  final String? healthSupport;
  final String? countryId;
  final String? countrycode;
  final String? jobTradeId;
  final String? languageId;
  final String? addressLine1;
  final String? addressLine2;
  final String? townCity;
  final String? region;
  final String? postcode;
  final String? addressCountryId;
  final String? addressCountryName;
}
