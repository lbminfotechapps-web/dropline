import 'package:dropline/features/me/domain/entities/role_task_entity.dart';
import 'package:dropline/features/project_setup/presentation/pages/project_setup_pages.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('project setup enables menus for granted tasks only', (tester) async {
    var areas = 0;
    var events = 0;
    var companies = 0;
    const access = RoleTaskResponseEntity(status: true, message: '', result: [
      RoleTaskEntity(adminTaskDetId: '1', roleTaskDefineId: '4', taskFlag: '0', roleTaskName: 'Areas'),
      RoleTaskEntity(adminTaskDetId: '2', roleTaskDefineId: '4', taskFlag: '1', roleTaskName: 'Areas'),
      RoleTaskEntity(adminTaskDetId: '3', roleTaskDefineId: '5', taskFlag: '0', roleTaskName: 'Events'),
      RoleTaskEntity(adminTaskDetId: '4', roleTaskDefineId: '3', taskFlag: '1', roleTaskName: 'People'),
    ]);
    await tester.pumpWidget(MaterialApp(home: ProjectSetupPage(
      projectAccess: access,
      onAreas: () => areas++,
      onEvents: () => events++,
      onCompaniesAndPeople: () => companies++,
    )));
    await tester.tap(find.text('Areas'));
    await tester.tap(find.text('Events'));
    await tester.tap(find.text('Companies & people'));
    expect(areas, 1);
    expect(events, 0);
    expect(companies, 1);
  });
}
