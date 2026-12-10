import 'package:dropline/features/companies/data/models/sub_company_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses subcompany details returned by the project search', () {
    final company = SubCompanyModel.fromJson({
      'fld_sub_company_id': '2',
      'fld_sub_company_name': 'Spark Trek',
      'fld_company_id': '1',
      'fld_project_id': '1',
      'fld_trade_id': '4',
      'fld_subcompany_no': 'DL-C-B9CC3B',
      'fld_project_name': 'Gaurav pride',
      'fld_project_type': 'Personal',
      'fld_company_name': 'aspire tech',
      'fld_trade_name': 'Finished',
      'fld_contractor_type': 'Sub sub contractor',
    });

    expect(company.id, '2');
    expect(company.subCompanyName, 'Spark Trek');
    expect(company.companyId, '1');
    expect(company.projectId, '1');
    expect(company.tradeId, '4');
    expect(company.subCompanyNo, 'DL-C-B9CC3B');
    expect(company.projectName, 'Gaurav pride');
    expect(company.projectType, 'Personal');
    expect(company.companyName, 'aspire tech');
    expect(company.tradeName, 'Finished');
    expect(company.contractorType, 'Sub sub contractor');
  });
}
