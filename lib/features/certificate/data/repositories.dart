import 'package:dropline/features/certificate/data/certificat_datasource.dart';
import 'package:dropline/features/certificate/data/certificate_model.dart';
import 'package:dropline/features/certificate/domain/repository/repository.dart';

class CertificateRepositoryImp implements CertificateRepository {
  final Certificatedatasource certificatedatasource;

  CertificateRepositoryImp(this.certificatedatasource);

  @override
  Future<void> storeCertificateData(Map<String, dynamic> jsonData) {
    return certificatedatasource.storeCertificateData(jsonData);
  }

  @override
  Future<List<CertificateModel>> getCertificateList(String userId,String type) {
    return certificatedatasource.getCertificateList(userId,type);
  }
}
