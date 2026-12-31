import 'package:dropline/features/certificate/data/certificate_model.dart';
import 'package:dropline/features/certificate/data/shared_profile_model.dart';
import 'package:dropline/features/certificate/domain/entity/certificate_invite_entity.dart';
import 'package:dropline/features/certificate/domain/repository/repository.dart';

class CertificateUsecase {
  final CertificateRepository certificateRepository;

  CertificateUsecase({required this.certificateRepository});

  Future<void> storeCertificateData(Map<String, dynamic> jsonData) async {
    return await certificateRepository.storeCertificateData(jsonData);
  }

  Future<List<CertificateModel>> getCertificateList(
    String userId,
    String type,
  ) {
    return certificateRepository.getCertificateList(userId, type);
  }

  Future<SharedProfileResponseModel> getSentReceivedCardList(
    String userId,
    String type,
  ) {
    return certificateRepository.getSentReceivedCardList(userId, type);
  }

  Future<void> shareCertificateInvite(Map<String, dynamic> jsonData) {
    return certificateRepository.shareCertificateInvite(jsonData);
  }

  Future<CertificateInviteResponseEntity> getSentReceivedCertificateList(
    String userId,
    String sendTo,
    String type,
  ) {
    return certificateRepository.getSentReceivedCertificateList(
      userId,
      sendTo,
      type,
    );
  }
}
