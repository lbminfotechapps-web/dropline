import 'package:dropline/features/certificate/data/certificate_model.dart';

abstract class CertificateRepository {
  Future<void> storeCertificateData(Map<String, dynamic> jsonData);

  

    Future<List<CertificateModel>> getCertificateList(String userId,String type);
}
