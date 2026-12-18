import 'package:dropline/features/companies/data/models/company_model.dart';
import 'package:dropline/features/companies/data/models/invite_people_model.dart';

import '../../domain/entities/sub_company_entity.dart';
import '../../domain/repository/sub_company_repo.dart';
import '../datasource/sub_company_datasource.dart';

class SubCompanyRepoImp implements SubCompanyRepo {
  final SubCompanyDatasource datasource;

  SubCompanyRepoImp(this.datasource);

  @override
  Future<SubCompanyResponseEntity> getSubCompanies({
    required String projectId,
    String subCompanyName = '',
    String companyId = '',
  }) => datasource.getSubCompanies(
    projectId: projectId,
    subCompanyName: subCompanyName,
    companyId: companyId,
  );

  @override
  Future<SubCompanyEntity> submitSubCompany({
    required String loginUserId,
    required String companyId,
    required String projectId,
    required String tradeId,
    required String subCompanyName,
    required String contractorType,
    String otherTradeName = '',
  }) {
    return datasource.submitSubCompany(
      loginUserId: loginUserId,
      companyId: companyId,
      projectId: projectId,
      tradeId: tradeId,
      subCompanyName: subCompanyName,
      contractorType: contractorType,
      otherTradeName: otherTradeName,
    );
  }

  @override
  Future<List<CompanyModel>> getMainCompany({required String loginUserId}) {
    return datasource.getMainCompany(loginUserId: loginUserId);
  }

  @override
  Future<InvitePeopleResponseModel> getInvitePeopleList({
    required String loginUserId,
    required String companyId,
        required String projectId,
          required String type,

  }) {
    return datasource.getInvitePeopleList(
      loginUserId: loginUserId,
      companyId: companyId,
      projectId: projectId,
      type: type
   
    );
  }
}
