import 'package:dropline/features/me/data/models/role_task_model.dart';
import 'package:dropline/features/me/domain/entities/role_task_entity.dart';
import 'package:dropline/features/project_setup/presentation/pages/project_setup_pages.dart';
import 'package:dropline/features/project_setup/presentation/pages/project_access_constants.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Areas is shown only for enabled area access or full access', (tester) async {
    RoleTaskResponseEntity access(String flag) => RoleTaskResponseEntity(
      status: true,
      message: '',
      result: [RoleTaskEntity(
        adminTaskDetId: '2',
        roleTaskDefineId: '6',
        taskFlag: flag,
        roleTaskName: 'Add or edit areas',
        taskType: 'A',
      )],
    );
    var opened = 0;
    await tester.pumpWidget(MaterialApp(home: ProjectSetupPage(
      projectAccess: access('1'), onAreas: () => opened++,
    )));
    expect(find.text('Areas'), findsOneWidget);
    await tester.tap(find.text('Areas'));
    expect(opened, 1);

    await tester.pumpWidget(MaterialApp(home: ProjectSetupPage(projectAccess: access('0'))));
    expect(find.text('Areas'), findsNothing);

    await tester.pumpWidget(const MaterialApp(home: ProjectSetupPage()));
    expect(find.text('Areas'), findsOneWidget);
  });

  test('add company follows the P flag independently of team access', () {
    const add = RoleTaskEntity(adminTaskDetId: '1', roleTaskDefineId: '16', taskFlag: '0', roleTaskName: 'Add companies to this project', taskType: 'P');
    const team = RoleTaskEntity(adminTaskDetId: '2', roleTaskDefineId: '17', taskFlag: '1', roleTaskName: 'Invite and manage your own team', taskType: 'IM');
    const addEnabled = RoleTaskEntity(adminTaskDetId: '3', roleTaskDefineId: '16', taskFlag: '1', roleTaskName: 'Add companies to this project', taskType: 'P');
    const both = RoleTaskResponseEntity(status: true, message: '', result: [add, team]);
    const teamOnly = RoleTaskResponseEntity(status: true, message: '', result: [team]);
    const addOnly = RoleTaskResponseEntity(status: true, message: '', result: [addEnabled]);
    expect(ProjectAccessConstants.canAddCompany(both), isFalse);
    expect(ProjectAccessConstants.canAddCompany(teamOnly), isFalse);
    expect(ProjectAccessConstants.canAddCompany(addOnly), isTrue);
  });

  testWidgets('view records alone does not show companies menu', (tester) async {
    const access = RoleTaskResponseEntity(status: true, message: '', result: [
      RoleTaskEntity(adminTaskDetId: '1', roleTaskDefineId: '16', taskFlag: '0', roleTaskName: 'Add companies', taskType: 'P'),
      RoleTaskEntity(adminTaskDetId: '2', roleTaskDefineId: '17', taskFlag: '0', roleTaskName: 'Manage team', taskType: 'IM'),
      RoleTaskEntity(adminTaskDetId: '3', roleTaskDefineId: '18', taskFlag: '1', roleTaskName: 'View company records', taskType: 'V'),
    ]);
    await tester.pumpWidget(const MaterialApp(home: ProjectSetupPage(projectAccess: access)));
    expect(find.text('Companies & people'), findsNothing);
  });

  test('role task type survives JSON round trip', () {
    final task = RoleTaskModel.fromJson({
      'fld_admin_task_det_id': '1',
      'fld_role_task_define_id': '99',
      'fld_task_flag': '1',
      'fld_role_task_name': 'Invite and manage your own team',
      'fld_task_type': 'IM',
    });
    expect(task.taskType, 'IM');
    expect(task.toJson()['fld_task_type'], 'IM');
  });

  testWidgets('project setup displays menus using enabled task types', (tester) async {
    var companies = 0;
    const access = RoleTaskResponseEntity(status: true, message: '', result: [
      RoleTaskEntity(adminTaskDetId: '1', roleTaskDefineId: '16', taskFlag: '0', roleTaskName: 'Add companies to this project', taskType: 'P'),
      RoleTaskEntity(adminTaskDetId: '2', roleTaskDefineId: '23', taskFlag: '1', roleTaskName: 'Invite and manage your own team', taskType: 'IM'),
      RoleTaskEntity(adminTaskDetId: '3', roleTaskDefineId: '999', taskFlag: '0', roleTaskName: 'Manage event categories and types', taskType: 'C'),
    ]);
    await tester.pumpWidget(MaterialApp(home: ProjectSetupPage(
      projectAccess: access,
      onCompaniesAndPeople: () => companies++,
    )));
    expect(find.text('Events'), findsNothing);
    expect(find.text('Companies & people'), findsOneWidget);
    await tester.tap(find.text('Companies & people'));
    expect(companies, 1);
  });
}
