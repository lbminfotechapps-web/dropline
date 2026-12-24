import 'package:dropline/features/certificate/data/certificate_model.dart';
import 'package:dropline/features/certificate/data/shared_profile_model.dart';

abstract class CertificateRepository {
  Future<void> storeCertificateData(Map<String, dynamic> jsonData);

  Future<List<CertificateModel>> getCertificateList(String userId, String type);

  Future<SharedProfileResponseModel> getSentReceivedCardList(
    String userId,
    String type,
  );


    Future<void> shareCertificateInvite(Map<String, dynamic> jsonData);
}
