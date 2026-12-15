import 'package:dio/dio.dart';
import 'package:dropline/features/companies/data/datasource/contractor_types.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const types = ['Sub Contractor', 'Sub Sub Contractor'];
  final requests = <RequestOptions>[];
  late Object response;
  final dio = Dio()
    ..interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          requests.add(request);
          handler.resolve(Response(requestOptions: request, data: response));
        },
      ),
    );
  setUp(() {
    requests.clear();
    response = {'status': true, 'message': 'success', 'result': types};
  });
  Future<List<String>> load(String login, String project) =>
      loadContractorTypes(
        dio: dio,
        userId: '7',
        loginMobile: login,
        projectMobile: project,
        projectId: '32',
        companyId: '15',
      );

  test('different mobiles post workspace IDs and return API types', () async {
    expect(await load('123', '456'), types);
    final request = requests.single;
    expect(request.method, 'POST');
    expect(request.path, '/get_contractors_type');
    expect(Map.fromEntries((request.data as FormData).fields), {
      'login_user_id': '7',
      'project_id': '32',
      'company_id': '15',
    });
  });
  test('different mobiles exclude Main Contractor from API types', () async {
    response = {
      'status': true,
      'result': ['Main Contractor', ' MAIN CONTRACTOR ', ...types],
    };
    expect(await load('123', '456'), types);
  });
  test('matching mobiles skip the API', () async {
    expect(await load('123', '123'), types);
    expect(requests, isEmpty);
  });
  test('blank mobiles use the API and accept string status', () async {
    response = '{"status":"true","result":["Sub Contractor"]}';
    expect(await load('', ''), ['Sub Contractor']);
    expect(requests, hasLength(1));
  });
  test('a missing mobile uses the API', () async {
    expect(await load('123', ''), types);
    expect(await load('', '456'), types);
    expect(requests, hasLength(2));
  });
  test('failed request preserves server message', () async {
    response = {'status': false, 'message': 'Company missing'};
    await expectLater(
      load('123', '456'),
      throwsA(
        isA<StateError>().having(
          (e) => e.message,
          'message',
          'Company missing',
        ),
      ),
    );
  });
}
