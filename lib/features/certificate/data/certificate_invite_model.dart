import 'package:dropline/features/certificate/domain/entity/certificate_invite_entity.dart';

class CertificateInviteResponseModel extends CertificateInviteResponseEntity {
  const CertificateInviteResponseModel({
    required super.status,
    required super.message,
    required super.result,
  });

  factory CertificateInviteResponseModel.fromJson(Map<String, dynamic> json) {
    final result = json['result'];

    return CertificateInviteResponseModel(
      status: json['status'] == true,
      message: json['message']?.toString() ?? '',
      result: result is List
          ? result
                .whereType<Map<String, dynamic>>()
                .map(CertificateInviteModel.fromJson)
                .toList()
          : const [],
    );
  }
}

class CertificateInviteModel extends CertificateInviteEntity {
  const CertificateInviteModel({
    required super.certInviteDetId,
    required super.id,
    required super.mobileNo,
    required super.inviteToId,
    required super.name,
    required super.certificateName,
    super.certificateFile,
    required super.shareFromEmpName,
    required super.shareFromMobileNo,
    required super.shareToEmpName,
    required super.shareToMobileNo,

  });

  factory CertificateInviteModel.fromJson(Map<String, dynamic> json) {
    return CertificateInviteModel(
      certInviteDetId: json['fld_cert_invite_det_id']?.toString() ?? '',
      id: json['fld_id']?.toString() ?? '',
      mobileNo: json['fld_mobile_no']?.toString() ?? '',
      inviteToId: json['fld_invite_to_id']?.toString() ?? '',
      name: json['fld_name']?.toString() ?? '',
      certificateName: json['fld_certificate_name']?.toString() ?? '',
      certificateFile: json['fld_certificate_file']?.toString() ?? '',
      shareFromEmpName: json['fld_share_from_emp_name']?.toString() ?? '',
      shareFromMobileNo: json['fld_share_from_mobile_no']?.toString() ?? '',
      shareToEmpName: json['fld_share_to_emp_name']?.toString() ?? '',
      shareToMobileNo: json['fld_share_to_mobile_no']?.toString() ?? '',

    );
  }
}
