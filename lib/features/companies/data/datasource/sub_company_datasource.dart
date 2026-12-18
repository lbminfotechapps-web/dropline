import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:dropline/core/api_constant/api_client.dart';
import 'package:dropline/features/companies/data/models/company_model.dart';
import 'package:dropline/features/companies/data/models/invite_people_model.dart';
import '../models/sub_company_model.dart';

abstract class SubCompanyDatasource {
  Future<SubCompanyResponseModel> getSubCompanies({
    required String projectId,
    String subCompanyName = '',
    String companyId = '',
  });
  Future<SubCompanyModel> submitSubCompany({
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

class SubCompanyDatasourceImpl implements SubCompanyDatasource {
  final Dio dio;

  SubCompanyDatasourceImpl(this.dio);

  @override
  Future<SubCompanyResponseModel> getSubCompanies({
    required String projectId,
    String subCompanyName = '',
    String companyId = '',
  }) async {
    if (projectId.trim().isEmpty)
      throw Exception('Please reopen the selected project from Me.');
    final response = await dio.post(
      ApiClient.getSubCompany,
      data: FormData.fromMap({
        'project_id': projectId,
        if (subCompanyName.trim().isNotEmpty)
          'subcompany_name': subCompanyName.trim(),
        if (companyId.trim().isNotEmpty) 'company_id': companyId.trim(),
      }),
    );
    final dynamic data = response.data is String
        ? jsonDecode(response.data as String)
        : response.data;
    if (data is! Map)
      throw const FormatException('Invalid subcompany response');
    if (data['status'] != true)
      throw Exception(
        data['message']?.toString() ?? 'Failed to load companies',
      );
    final dynamic result = data['result'];
    if (result is! List) throw const FormatException('Invalid subcompany list');
    return SubCompanyResponseModel.fromJson(Map<String, dynamic>.from(data));
  }

  @override
  Future<SubCompanyModel> submitSubCompany({
    required String loginUserId,
    required String companyId,
    required String projectId,
    required String tradeId,
    required String subCompanyName,
    required String contractorType,
    String otherTradeName = '',
  }) async {
    try {
      final params = <String, String>{
        'login_user_id': loginUserId,
        'company_id': companyId,
        'project_id': projectId,
        'trade_id': tradeId,
        'subcompany_name': subCompanyName,
        'contractor_type': contractorType,
        if (otherTradeName.isNotEmpty) 'trade_other': otherTradeName,
      };

      print('SUB COMPANY POST PARAMETERS: $params');

      final response = await dio.post(
        ApiClient.submitSubCompanies,
        data: FormData.fromMap(params),
      );

      final dynamic decoded = response.data is String
          ? jsonDecode(response.data as String)
          : response.data;
      if (decoded is! Map) {
        throw const FormatException('Invalid sub company response');
      }
      final data = Map<String, dynamic>.from(decoded);

      if (data['status'] == true) {
        final result = data['result'];

        if (result is List && result.isNotEmpty) {
          return SubCompanyModel.fromJson(
            Map<String, dynamic>.from(result.first as Map),
          );
        }

        throw Exception('Sub company details not found');
      }

      throw Exception(
        data['message']?.toString() ?? 'Failed to submit sub company',
      );
    } on DioException catch (e) {
      throw Exception(
        e.response?.data is Map
            ? (e.response?.data['message']?.toString() ??
                  e.message ??
                  'Network error')
            : (e.message ?? 'Network error'),
      );
    }
  }

  @override
  Future<List<CompanyModel>> getMainCompany({
    required String loginUserId,
  }) async {
    try {
      final params = <String, String>{'login_user_id': loginUserId};

      print('GET COMPANY POST PARAMETERS: $params');

      final response = await dio.post(
        ApiClient.getCompanies,
        data: FormData.fromMap(params),
      );

      final dynamic decoded = response.data is String
          ? jsonDecode(response.data as String)
          : response.data;
      if (decoded is! Map) {
        throw const FormatException('Invalid sub company response');
      }
      final data = Map<String, dynamic>.from(decoded);

      if (data['status'] == true) {
        final result = data['result'];

        if (result is List) {
          return result
              .map(
                (item) => CompanyModel.fromJson(
                  Map<String, dynamic>.from(item as Map),
                ),
              )
              .toList();
        }

        throw Exception('Get companys not found');
      }

      throw Exception(data['message']?.toString() ?? 'Failed to get  company');
    } on DioException catch (e) {
      throw Exception(
        e.response?.data is Map
            ? (e.response?.data['message']?.toString() ??
                  e.message ??
                  'Network error')
            : (e.message ?? 'Network error'),
      );
    }
  }

  @override
  Future<InvitePeopleResponseModel> getInvitePeopleList({
    required String loginUserId,
    required String companyId,
    required String projectId,
    required String type,
  }) async {
    try {
      final params = <String, String>{
        'login_user_id': loginUserId,
        if (type.trim().isNotEmpty) 'type': type.trim(),
        if (projectId.trim().isNotEmpty) 'project_id': projectId.trim(),
        if (companyId.trim().isNotEmpty) 'comapny_id': companyId.trim(),
      };

      print('GET INVITE PEOPLE PARAMETERS: $params');

      final response = await dio.post(
        ApiClient.getAdminInvite,
        data: FormData.fromMap(params),
      );
      print('invite people response  $response');

      final dynamic decoded = response.data is String
          ? jsonDecode(response.data as String)
          : response.data;

      if (decoded is! Map) {
        throw const FormatException('Invalid invite people response');
      }

      final data = Map<String, dynamic>.from(decoded);

      if (data['status'] != true) {
        throw Exception(
          data['message']?.toString() ?? 'Failed to get invite people list',
        );
      }

      if (data['result'] is! List) {
        throw const FormatException('Invalid invite people list');
      }

      return InvitePeopleResponseModel.fromJson(data);
    } on DioException catch (e) {
      final responseData = e.response?.data;

      String? serverMessage;

      if (responseData is Map) {
        serverMessage = responseData['message']?.toString();
      } else if (responseData is String) {
        try {
          final decoded = jsonDecode(responseData);

          if (decoded is Map) {
            serverMessage = decoded['message']?.toString();
          }
        } on FormatException {
          // The server response is not JSON.
        }
      }

      throw Exception(serverMessage ?? e.message ?? 'Network error');
    }
  }
}
