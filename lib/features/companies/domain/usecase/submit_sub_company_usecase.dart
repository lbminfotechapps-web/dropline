import 'package:dropline/features/companies/data/models/company_model.dart';
import 'package:dropline/features/companies/data/models/invite_people_model.dart';

import '../entities/sub_company_entity.dart';
import '../repository/sub_company_repo.dart';

class SubmitSubCompanyUsecase {
  final SubCompanyRepo repository;

  SubmitSubCompanyUsecase(this.repository);

  Future<SubCompanyEntity> call({
    required String loginUserId,
    required String companyId,
    required String projectId,
    required String tradeId,
    required String subCompanyName,
    required String contractorType,
    String otherTradeName = '',
  }) {
    return repository.submitSubCompany(
      loginUserId: loginUserId,
      companyId: companyId,
      projectId: projectId,
      tradeId: tradeId,
      subCompanyName: subCompanyName,
      contractorType: contractorType,
      otherTradeName: otherTradeName,
    );
  }

  Future<List<CompanyModel>> getMainCompany({required String loginUserId}) {
    return repository.getMainCompany(loginUserId: loginUserId);
  }

  Future<InvitePeopleResponseModel> getInvitePeopleList({
    required String loginUserId,
    required String companyId,
        required String projectId,
          required String type,
  }) {
    return repository.getInvitePeopleList(
      loginUserId: loginUserId,
      companyId: companyId,
      projectId: projectId,
      type: type

    );
  }
}
