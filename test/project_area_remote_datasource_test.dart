import 'package:dio/dio.dart';
import 'package:dropline/features/event/data/datasources/project_area_remote_datasource.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<List<dynamic>> load(List<Map<String, dynamic>> buildings) {
    final dio = Dio()
      ..interceptors.add(InterceptorsWrapper(
        onRequest: (options, handler) => handler.resolve(Response(
          requestOptions: options,
          data: {'status': true, 'result': {'buildings': buildings}},
        )),
      ));
    return ProjectAreaRemoteDataSource(dio)
        .getProjectAreas(userId: '1', projectId: '3');
  }

  test('keeps a partial area and its detail ID through empty placeholders', () async {
    final areas = await load([
      {'building_id': '4', 'building_name': 'Building', 'levels': [
        {'level_id': '', 'level_name': '', 'apartments': [
          {'apartment_id': '', 'apartment_name': null, 'rooms': [
            {'area_detail_id': '3', 'room_id': '', 'room_name': ''},
          ]},
        ]},
      ]},
    ]);
    expect(areas, hasLength(1));
    expect(areas.single.name, 'Building');
    expect(areas.single.areaDetailId, '3');
  });

  test('keeps valid siblings and partial levels', () async {
    final areas = await load([
      {'building_id': '4', 'building_name': 'Building', 'levels': [
        {'level_id': '5', 'level_name': 'Level', 'apartments': [
          {'apartment_id': '', 'apartment_name': '', 'rooms': [
            {'area_detail_id': '6', 'room_id': '', 'room_name': ''},
          ]},
        ]},
        {'level_id': '', 'level_name': '', 'apartments': []},
      ]},
    ]);
    expect(areas.map((area) => area.name), ['Building', 'Level']);
    expect(areas.last.areaDetailId, '6');
    expect(areas.last.parentId, areas.first.key);
  });

  test('skips an unnamed first building and retains the next one', () async {
    Map<String, dynamic> building(String id, String name, String detailId) => {
      'building_id': id,
      'building_name': name,
      'levels': [
        {'level_id': '', 'level_name': '', 'apartments': [
          {'apartment_id': '', 'apartment_name': null, 'rooms': [
            {'area_detail_id': detailId, 'room_id': '', 'room_name': ''},
          ]},
        ]},
      ],
    };
    final areas = await load([
      building('4', '', '3'),
      building('8', 'Vvvv', '5'),
    ]);
    expect(areas, hasLength(1));
    expect(areas.single.name, 'Vvvv');
    expect(areas.single.areaDetailId, '5');
  });
}
