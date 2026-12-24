import 'package:equatable/equatable.dart';
import 'package:intl/intl.dart';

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

  bool isExpired({DateTime? now}) {
    if (expiryFlag.trim() == '0') return false;
    final value = expiryDate.trim();
    if (value.isEmpty) return false;
    var expiry = DateTime.tryParse(value);
    if (expiry == null) {
      try {
        expiry = DateFormat('dd-MM-yyyy').parseStrict(value);
      } on FormatException {
        return false;
      }
    }
    final current = now ?? DateTime.now();
    return DateTime(expiry.year, expiry.month, expiry.day)
        .isBefore(DateTime(current.year, current.month, current.day));
  }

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
