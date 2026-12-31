import 'package:equatable/equatable.dart';

abstract class CertificateEvent extends Equatable {
  const CertificateEvent();

  @override
  List<Object?> get props => [];
}

class StoreCertificateEvent extends CertificateEvent {
  final Map<String, dynamic> jsonData;

  const StoreCertificateEvent({required this.jsonData});

  @override
  List<Object?> get props => [jsonData];
}

class GetCertificateEvent extends CertificateEvent {
  final String userId;
  final String type;

  const GetCertificateEvent({required this.userId, required this.type});

  @override
  List<Object?> get props => [userId, type];
}

class GetSentReceivedCardEvent extends CertificateEvent {
  final String userId;
  final String type;

  const GetSentReceivedCardEvent({required this.userId, required this.type});

  @override
  List<Object?> get props => [userId, type];
}

class ShareCertificateInvite extends CertificateEvent {
  final Map<String, dynamic> jsonData;

  const ShareCertificateInvite({required this.jsonData});

  @override
  List<Object?> get props => [jsonData];
}

class GetSentReceivedCertificateEvent extends CertificateEvent {
  final String userId;
  final String sendTo;
  final String type;

  const GetSentReceivedCertificateEvent({
    required this.userId,
    required this.type,
    required this.sendTo,
  });

  @override
  List<Object?> get props => [userId, type, sendTo];
}
