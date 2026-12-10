import 'package:equatable/equatable.dart';

class CertificateEntity extends Equatable {
  final String certificateId;
  final String certificateName;
  final String expiryDate;
  final String issuedBy;
  final String expiryFlag;
  final String certificateFile;

  const CertificateEntity({
    required this.certificateId,
    required this.certificateName,
    required this.expiryDate,
    required this.issuedBy,
    required this.expiryFlag,
    required this.certificateFile,
  });

  @override
  List<Object?> get props => [
        certificateId,
        certificateName,
        expiryDate,
        issuedBy,
        expiryFlag,
        certificateFile,
      ];
}