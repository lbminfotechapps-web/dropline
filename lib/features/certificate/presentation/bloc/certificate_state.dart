import 'package:dropline/features/certificate/domain/entity/certificate_entity.dart';
import 'package:equatable/equatable.dart';

enum CertificateStatus { initial, loading, success, failure }

class Certificatestate extends Equatable {
  final CertificateStatus status;
  final String? errorMessage;
  final List<CertificateEntity> certificates;

  const Certificatestate({
    this.status = CertificateStatus.initial,
    this.errorMessage,
    this.certificates = const [],
  });

  Certificatestate copyWith({
    CertificateStatus? status,
    String? errorMessage,
    List<CertificateEntity>? certificates,
  }) {
    return Certificatestate(
      status: status ?? this.status,
      errorMessage: errorMessage,
      certificates: certificates ?? this.certificates,
    );
  }

  @override
  List<Object?> get props => [status, errorMessage, certificates];
}
