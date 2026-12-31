import 'package:dropline/features/certificate/data/certificat_datasource.dart';
import 'package:dropline/features/certificate/data/certificate_model.dart';
import 'package:dropline/features/certificate/data/shared_profile_model.dart';
import 'package:dropline/features/certificate/domain/entity/certificate_invite_entity.dart';
import 'package:dropline/features/certificate/domain/repository/repository.dart';

class CertificateRepositoryImp implements CertificateRepository {
  final Certificatedatasource certificatedatasource;

  CertificateRepositoryImp(this.certificatedatasource);

  @override
  Future<void> storeCertificateData(Map<String, dynamic> jsonData) {
    return certificatedatasource.storeCertificateData(jsonData);
  }

  @override
  Future<List<CertificateModel>> getCertificateList(
    String userId,
    String type,
  ) {
    return certificatedatasource.getCertificateList(userId, type);
  }

  @override
  Future<SharedProfileResponseModel> getSentReceivedCardList(
    String userId,
    String type,
  ) {
    return certificatedatasource.getSentReceivedCardList(userId, type);
  }

  @override
  Future<void> shareCertificateInvite(Map<String, dynamic> jsonData) {
    return certificatedatasource.shareCertificateInvite(jsonData);
  }

  @override
  Future<CertificateInviteResponseEntity> getSentReceivedCertificateList(
    String userId,
    String sendTo,
    String type,
  ) {
    return certificatedatasource.getSentReceivedCertificateList(
      userId,
      sendTo,
      type,
    );
  }
}
