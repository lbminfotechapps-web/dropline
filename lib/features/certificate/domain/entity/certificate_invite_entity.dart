class CertificateInviteResponseEntity {
  final bool status;
  final String message;
  final List<CertificateInviteEntity> result;

  const CertificateInviteResponseEntity({
    required this.status,
    required this.message,
    required this.result,
  });
}

class CertificateInviteEntity {
  final String certInviteDetId;
  final String id;
  final String mobileNo;
  final String inviteToId;
  final String name;
  final String certificateName;
  final String certificateFile;
  final String shareFromEmpName;
  final String shareFromMobileNo;
  final String shareToEmpName;
  final String shareToMobileNo;


  const CertificateInviteEntity({
    required this.certInviteDetId,
    required this.id,
    required this.mobileNo,
    required this.inviteToId,
    required this.name,
    required this.certificateName,
    this.certificateFile = '',
    required this.shareFromEmpName,
    required this.shareFromMobileNo,
    required this.shareToEmpName,
    required this.shareToMobileNo,

  });
}
