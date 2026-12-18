import 'package:dropline/features/companies/data/models/company_model.dart';
import 'package:dropline/features/companies/data/models/invite_people_model.dart';

import '../entities/sub_company_entity.dart';

abstract class SubCompanyRepo {
  Future<SubCompanyResponseEntity> getSubCompanies({
    required String projectId,
    String subCompanyName = '',
    String companyId = '',
  });
  Future<SubCompanyEntity> submitSubCompany({
    required String loginUserId,
    required String companyId,
    required String projectId,
    required String tradeId,
    required String subCompanyName,
    required String contractorType,
    String otherTradeName = '',
  });

  Future<List<CompanyModel>> getMainCompany({required String loginUserId});

  Future<InvitePeopleResponseModel> getInvitePeopleList({
    required String loginUserId,
    required String companyId,
    required String projectId,
      required String type,
  });
}
