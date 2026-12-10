

import 'package:dropline/features/certificate/domain/entity/certificate_entity.dart';

class CertificateModel extends CertificateEntity {
  const CertificateModel({
    required super.certificateId,
    required super.certificateName,
    required super.expiryDate,
    required super.issuedBy,
    required super.expiryFlag,
    required super.certificateFile,
  });

  factory CertificateModel.fromJson(Map<String, dynamic> json) {
    return CertificateModel(
      certificateId: json['fld_certificate_id']?.toString() ?? '',
      certificateName: json['fld_certificate_name']?.toString() ?? '',
      expiryDate: json['fld_expiry_date']?.toString() ?? '',
      issuedBy: json['fld_issued_by']?.toString() ?? '',
      expiryFlag: json['fld_expiry_flag']?.toString() ?? '',
      certificateFile: json['fld_certificate_file']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'fld_certificate_id': certificateId,
      'fld_certificate_name': certificateName,
      'fld_expiry_date': expiryDate,
      'fld_issued_by': issuedBy,
      'fld_expiry_flag': expiryFlag,
      'fld_certificate_file': certificateFile,
    };
  }
}