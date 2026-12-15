import 'package:dropline/core/di/global_di.dart';
import 'package:dropline/core/secure_storage/secure_storage.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:dropline/core/theme/app_theme.dart';
import 'package:dropline/core/theme/appcolors.dart';
import 'package:dropline/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dropline/features/dashboard/data/model/project_model.dart';
import 'package:dropline/features/dashboard/domain/entity/project_entity.dart';
import 'package:dropline/features/dashboard/domain/usecase/dashboard_usecase.dart';
import 'package:dropline/features/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'package:dropline/features/dashboard/presentation/widgets/dashboard_project_card.dart';
import 'package:dropline/features/me/domain/entities/project_entity.dart' as me;
import 'package:dropline/features/me/domain/repositories/project_repository.dart';
import 'package:dropline/features/me/domain/usecases/get_projects_usecase.dart';
import 'package:dropline/features/me/presentation/bloc/project_bloc.dart';
import 'package:dropline/features/newproject/domain/entity/project_submission.dart';
import 'package:dropline/features/newproject/domain/repository/project_repo.dart';
import 'package:dropline/features/newproject/domain/usecase/submit_project_usecase.dart';
import 'package:dropline/features/newproject/presentation/pages/new_project.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

class _Projects extends Fake implements DashboardUsecase {
  @override
  Future<ProjectResponseEntity> getProjects() async => ProjectResponseEntity(
    status: true,
    message: '',
    result: [
      ProjectModel.fromJson({
        'fld_project_id': '1',
        'fld_project_name': 'Office',
        'fld_project_type': 'Business',
      }),
    ],
  );
}

class _SignedInStorage extends SecureStorage {
  _SignedInStorage() : super(const FlutterSecureStorage());

  @override
  Future<String> getUserId() async => '1';
}

class _ProjectRepository implements ProjectRepository {
  @override
  Future<List<me.ProjectEntity>> getProjects(String userId) async => [
    const me.ProjectEntity(
      createdByName: 'Owner',
      createdById: '1',
      createdByMobNo: '',
      projectId: '1',
      projectName: 'Office',
      projectType: 'Business',
      companyId: '',
      companyName: '',
    ),
    const me.ProjectEntity(
      createdByName: 'Owner',
      createdById: '1',
      createdByMobNo: '',
      projectId: '1',
      projectName: 'Office',
      projectType: 'Business',
      companyId: '',
      companyName: '',
    ),
  ];
}

class _ProjectSubmissions implements ProjectRepo {
  final requests = <ProjectSubmission>[];

  @override
  Future<ProjectSubmissionResponse> addProject(ProjectSubmission request) async {
    requests.add(request);
    return ProjectSubmissionResponse(
      status: true,
      message: 'Project inserted successfully.',
      result: [
        SubmittedProject(
          projectId: '5',
          projectName: request.projectName,
          projectType: request.projectType,
          companyId: '0',
          companyName: '',
        ),
      ],
    );
  }
}

void main() {
  setUp(() {
    sl.registerFactory<ProjectBloc>(
      () => ProjectBloc(GetProjectsUseCase(_ProjectRepository())),
    );
  });
  tearDown(() => sl.unregister<ProjectBloc>());
  testWidgets('Dashboard switch updates the palette and saves the choice', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    sl.registerSingleton<SecureStorage>(
      SecureStorage(const FlutterSecureStorage()),
    );
    addTearDown(() => sl.unregister<SecureStorage>());
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final bloc = DashboardBloc(_Projects());
    final controller = AppThemeController();
    addTearDown(bloc.close);
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      RepositoryProvider.value(
        value: controller,
        child: BlocProvider.value(
          value: bloc,
          child: ValueListenableBuilder<bool>(
            valueListenable: controller.whiteTheme,
            builder: (context, enabled, child) => MaterialApp(
              theme: ThemeData(
                extensions: [if (enabled) const WhiteAppTheme()],
              ),
              themeAnimationDuration: Duration.zero,
              home: child,
            ),
            child: const DashboardPage(),
          ),
        ),
      ),
    );

    Color? dashboardBackground() =>
        tester.widget<Scaffold>(find.byType(Scaffold).first).backgroundColor;

    final whiteTheme = find.byType(Switch);
    expect(dashboardBackground(), AppColors.background);
    await tester.tap(whiteTheme);
    await tester.pumpAndSettle();
    expect(dashboardBackground(), WhiteAppTheme.background);
    expect(tester.widget<Switch>(whiteTheme).value, isTrue);

    final restored = AppThemeController();
    addTearDown(restored.dispose);
    await tester.pump();
    expect(restored.whiteTheme.value, isTrue);

    await tester.tap(whiteTheme);
    await tester.pumpAndSettle();
    expect(dashboardBackground(), AppColors.background);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Picker labels project types and retains newly added projects', (
    tester,
  ) async {
    final submissions = _ProjectSubmissions();
    sl.registerSingleton<SecureStorage>(_SignedInStorage());
    sl.registerSingleton(SubmitProjectUsecase(submissions));
    addTearDown(() => sl.unregister<SecureStorage>());
    addTearDown(() => sl.unregister<SubmitProjectUsecase>());
    final bloc = DashboardBloc(_Projects());
    addTearDown(bloc.close);
    ProjectEntity? selected;
    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider.value(
          value: bloc,
          child: Scaffold(
            body: DashboardProjectCard(
              onProjectSelected: (project) => selected = project,
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Select project'));
    await tester.pumpAndSettle();
    expect(find.text('Office'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Business').first);
    await tester.pumpAndSettle();
    expect(find.byType(NewProjectPage), findsOneWidget);
    Navigator.of(tester.element(find.byType(NewProjectPage))).pop();
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'New site');
    await tester.tap(find.text('Add'));
    await tester.pump();
    expect(selected, isNull);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final request = submissions.requests.single;
    expect(request.userId, '1');
    expect(request.projectType, 'Personal');
    expect(request.projectName, 'New site');
    expect(request.companyId, isEmpty);
    expect(request.newCompanyName, isEmpty);
    expect(selected?.projectId, '5');
    expect(selected?.projectName, 'New site');
    expect(selected?.typeLabel, 'Personal');
    expect(find.text('Project setup'), findsOneWidget);
    expect(find.text('Events'), findsOneWidget);
    expect(find.text('Areas'), findsOneWidget);
    expect(find.text('New site'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Select project'));
    await tester.pumpAndSettle();
    expect(find.text('New site'), findsOneWidget);
    expect(find.text('Office'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
