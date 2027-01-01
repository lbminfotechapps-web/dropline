import 'package:dropline/core/di/project_event_di.dart';
import 'package:dropline/core/secure_storage/secure_storage.dart';
import 'package:dropline/core/router/bottom_navigation.dart';
import 'package:dropline/core/theme/appcolors.dart';
import 'package:dropline/core/theme/app_theme.dart';

import 'package:dropline/features/project_setup/presentation/pages/area_labels.dart';
import 'package:dropline/features/me/domain/entities/role_task_entity.dart';
import 'package:dropline/features/project_setup/presentation/pages/project_access_constants.dart';
import 'package:dropline/features/projectevent/presentation/bloc/project_event_bloc.dart';
import 'package:flutter/material.dart';
import 'package:dropline/core/utility/widgets/appbar.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:dropline/features/projectevent/presentation/project_event.dart';
import 'package:dropline/features/companies/presentation/companies_people.dart';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Project configuration menu, styled to match the project setup reference.
class ProjectSetupPage extends StatelessWidget {
  const ProjectSetupPage({
    super.key,
    this.projectId = '',
    this.companyId = '',
    this.projectMobile = '',
    this.projectName = 'Laxmi Gauri',
    this.companyName = 'Apex Build',
    this.tradeName = '',
    this.createdById = '',
    this.createdByName = '',
    this.showCompanyInSubtitle = true,
    this.onCompaniesAndPeople,
    this.onAreas,
    this.onEvents,
    this.onMasterFlows,
    this.onBackToProject,
    this.projectAccess,
  });

  final String projectId;
  final String companyId;
  final String projectMobile;
  final String projectName;
  final String companyName;
  final String tradeName;
  final String createdById;
  final String createdByName;
  final bool showCompanyInSubtitle;
  final VoidCallback? onCompaniesAndPeople;
  final VoidCallback? onAreas;
  final VoidCallback? onEvents;
  final VoidCallback? onMasterFlows;
  final VoidCallback? onBackToProject;
  final RoleTaskResponseEntity? projectAccess;

  static const _background = Color(0xFF092A3B);
  static const _surface = Color(0xFF0D3042);
  static const _border = Color(0xFF31576B);
  static const _muted = Color(0xFF8EB5C9);
  static const _foreground = Color(0xFFF0F4FC);

  @override
  Widget build(BuildContext context) {
    final accent = context.accentColor(AppColors.primary);
    bool hasAccess(Set<String> taskTypes) {
      // Existing project creator full-access behavior.
      if (projectAccess == null) {
        debugPrint('Project access: Full access');
        return true;
      }

      if (!projectAccess!.status) {
        return false;
      }

      final bool allowed = projectAccess!.result.any(
        (task) => task.isEnabled && taskTypes.contains(task.taskType.trim().toUpperCase()),
      );

      debugPrint('Checking task types: $taskTypes');
      debugPrint('Access allowed: $allowed');

      for (final task in projectAccess!.result) {
        debugPrint(
          'Task type: ${task.taskType} '
          '| Enabled: ${task.isEnabled}',
        );
      }

      return allowed;
    }

    void goBack() {
      if (onBackToProject != null) {
        onBackToProject!();
      } else {
        if (context.canPop()) context.pop();
      }
    }

    return WorkspaceDirectExit(
      child: Scaffold(
        backgroundColor: context.backgroundColor(_background),
        appBar: CustomAppBar(
          title: 'Project setup',
          subtitle: showCompanyInSubtitle
              ? '$projectName · $companyName'
              : projectName,
          onBackPressed: goBack,
        ),
        body: SafeArea(
          top: false,
          child: LayoutBuilder(
            builder: (context, constraints) {
              // The supplied reference is 262 logical pixels wide.
              final scale = (constraints.maxWidth / 262).clamp(1.0, 1.6);
              Widget menuItem(
                String title,
                String subtitle,
                VoidCallback? onTap, {
                double subtitleFontSize = 8,
                bool enabled = true,
              }) {
                if (!enabled) return const SizedBox.shrink();
                return Opacity(
                  opacity: enabled ? 1 : 0.45,
                  child: Padding(
                    padding: EdgeInsets.only(bottom: 7 * scale),
                    child: Material(
                      color: context.surfaceColor(_surface),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(9 * scale),
                        side: BorderSide(
                          color: context.borderColor(_border),
                          width: 0.7,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: enabled ? onTap : null,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(minHeight: 41 * scale),
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 10 * scale,
                              vertical: 7 * scale,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        title,
                                        style: TextStyle(
                                          color: context.foregroundColor(
                                            _foreground,
                                          ),
                                          fontSize: 10 * scale,
                                          fontWeight: FontWeight.w500,
                                          letterSpacing: 0.15 * scale,
                                        ),
                                      ),
                                      SizedBox(height: 2 * scale),
                                      Text(
                                        subtitle,
                                        style: TextStyle(
                                          color: context.mutedColor(_muted),
                                          fontSize: subtitleFontSize * scale,
                                          height: 1.25,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                SizedBox(width: 8 * scale),
                                Icon(
                                  Icons.chevron_right,
                                  color: context.mutedColor(_muted),
                                  size: 16 * scale,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }

              return Padding(
                padding: EdgeInsets.fromLTRB(
                  12 * scale,
                  9 * scale,
                  13 * scale,
                  12 * scale,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            menuItem(
                              'Areas',
                              'Set up the places where work happens',
                              onAreas ??
                                  () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => AreaLabels(
                                        projectId: projectId,
                                        companyId: companyId,
                                        projectName: projectName,
                                        companyName: companyName,
                                      ),
                                    ),
                                  ),
                              enabled: hasAccess({
                                ProjectAccessConstants.manageAreas,
                              }),
                              // context.push<Map<String, dynamic>>(
                              //   Uri(
                              //     path: AppRouter.areaLabels,
                              //     queryParameters: {
                              //       'projectName': projectName,
                              //       'projectId': projectId,
                              //     },
                              //   ).toString(),
                              // ),
                            ),
                            menuItem(
                              'Events',
                              'Categories and events for your records',
                              onEvents ??
                                  () async {
                                    try {
                                      // Initialize SecureStorage
                                      final secureStorage = SecureStorage(
                                        const FlutterSecureStorage(),
                                      );

                                      // Get actual logged-in user ID
                                      final loginUserId =
                                          (await secureStorage.getUserId())
                                              .trim();

                                      if (!context.mounted) return;

                                      if (loginUserId.isEmpty) {
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Login user ID not found',
                                            ),
                                          ),
                                        );
                                        return;
                                      }

                                      if (projectId.trim().isEmpty) {
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Project ID not found',
                                            ),
                                          ),
                                        );
                                        return;
                                      }

                                      // Initialize Project Event DI
                                      await initProjectEventDi();

                                      if (!context.mounted) return;

                                      // Open Project Event Page
                                      Navigator.of(context).push<bool>(
                                        MaterialPageRoute<bool>(
                                          builder: (_) =>
                                              BlocProvider<ProjectEventBloc>(
                                                create: (_) =>
                                                    sl<ProjectEventBloc>(),
                                                child: ProjectEventPage(
                                                  loginUserId: loginUserId,
                                                  projectId: projectId,
                                                  companyId: companyId,
                                                  projectName: projectName,
                                                  companyName: companyName,
                                                ),
                                              ),
                                        ),
                                      );
                                    } catch (e) {
                                      if (!context.mounted) return;

                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'Unable to open events. Please try again.',
                                          ),
                                        ),
                                      );

                                      debugPrint(
                                        'Unable to open project events',
                                      );
                                    }
                                  },
                              enabled: hasAccess({
                                ProjectAccessConstants.manageEventCategories,
                              }),
                            ),
                            menuItem(
                              'Companies & people',
                              'Company IDs, Admins, teams and permissions',
                              onCompaniesAndPeople ??
                                  () => Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => CompaniesPeoplePage(
                                        projectId: projectId,
                                        projectMobile: projectMobile,
                                        companyId: companyId,
                                        projectName: projectName,
                                        companyName: companyName,
                                        tradeName: tradeName,
                                        createdById: createdById,
                                        createdByName: createdByName,
                                        canAddCompany: ProjectAccessConstants
                                            .canAddCompany(projectAccess),
                                        canManageTeam: hasAccess({
                                          ProjectAccessConstants.manageOwnTeam,
                                        }),
                                      ),
                                    ),
                                  ),
                              subtitleFontSize: 7,
                              enabled: hasAccess(
                                ProjectAccessConstants.companiesAndPeople,
                              ),
                            ),

                            // menuItem(
                            //   'Set HandOvers',
                            //   'Activities, references, companies and areas',
                            //   onMasterFlows ??
                            //       () {
                            //         context.push(
                            //           Uri(
                            //             path: AppRouter.projectHome,
                            //             queryParameters: {
                            //               'projectName': projectName,
                            //               'projectType': '',
                            //               'projectId': projectId,
                            //               'companyId': companyId,
                            //               'companyName': companyName,
                            //             },
                            //           ).toString(),
                            //         );
                            //         // context.push(
                            //         //   Uri(
                            //         //     path: AppRouter.masterFlow,
                            //         //     queryParameters: {
                            //         //       'projectId': projectId,
                            //         //       'companyId': companyId,
                            //         //       'projectName': projectName,
                            //         //       'companyName': companyName,
                            //         //     },
                            //         //   ).toString(),
                            //         // );
                            //       },
                            // ),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(height: 12 * scale),
                    SizedBox(
                      width: double.infinity,
                      height: 55,
                      child: FilledButton(
                        onPressed: goBack,
                        style: FilledButton.styleFrom(
                          backgroundColor: accent,
                          foregroundColor: WhiteAppTheme.isEnabled(context)
                              ? Colors.white
                              : AppColors.primaryText,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text('Back to project'),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
