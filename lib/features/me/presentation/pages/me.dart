import 'dart:async';

import 'package:dropline/core/secure_storage/secure_storage.dart';
import 'package:dropline/core/theme/app_theme.dart';
import 'package:dropline/features/certificate/presentation/pages/certificates.dart';
import 'package:dropline/features/myMoney/presentation/pages/myWork_myMoney.dart';
import 'package:dropline/features/project_setup/presentation/pages/project_setup_pages.dart';
import 'package:dropline/features/project_setup/presentation/pages/project_access_constants.dart';

import '../../domain/entities/project_entity.dart';
import '../../domain/entities/role_task_entity.dart';
import 'package:dropline/features/certificate/presentation/pages/dropline_card.dart';
import 'package:dropline/core/utility/widgets/appbar.dart';
import 'invitations_page.dart';
import 'package:flutter/material.dart';
import 'package:dropline/core/router/app_router.dart';
import 'package:go_router/go_router.dart';
import 'package:dropline/features/newproject/domain/entity/project_submission.dart';
import 'package:dropline/features/newproject/presentation/pages/new_project.dart';
import 'package:dropline/core/di/global_di.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/project_bloc.dart';
import '../bloc/project_event.dart';
import '../bloc/project_state.dart';

class MePage extends StatefulWidget {
  const MePage({
    super.key,
    this.onStartWork,
    this.sentInvitationCount = 0,
    this.receivedInvitationCount = 0,
  });

  final int sentInvitationCount;
  final int receivedInvitationCount;

  final VoidCallback? onStartWork;

  @override
  State<MePage> createState() => _MePageState();
}

class _MePageState extends State<MePage> {
  String _category = 'All';
  String _query = '';
  bool _showSearch = false;
  bool _loadingProjectAccess = false;
  String? _loadingProjectId;

  String userId = '';

  late final ProjectBloc _projectBloc;
  bool _wasVisible = false;

  @override
  void initState() {
    super.initState();
    _projectBloc = sl<ProjectBloc>();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isVisible =
        TickerMode.of(context) && (ModalRoute.of(context)?.isCurrent ?? true);
    if (isVisible && !_wasVisible) _loadUserAndFetchProjects();
    _wasVisible = isVisible;
  }

  Future<void> _loadUserAndFetchProjects() async {
    userId = (await sl<SecureStorage>().getUserId()).trim();
    if (!mounted) return;
    final completion = Completer<void>();
    _projectBloc.add(FetchProjectsEvent(userId, completion: completion));
    await completion.future;
  }

  Future<void> _openProject(ProjectEntity project) async {
    if (_loadingProjectAccess) return;
    final projectId = project.projectId.trim();
    final loginUserId = userId.trim();
    if (projectId.isEmpty || loginUserId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to load project access. Please try again.'),
        ),
      );
      return;
    }
    setState(() {
      _loadingProjectAccess = true;
      _loadingProjectId = projectId;
    });
    ProjectBloc? accessBloc;
    try {
      RoleTaskResponseEntity? access;
      if (project.createdById.trim() != loginUserId) {
        accessBloc = sl<ProjectBloc>();
        final response = accessBloc.stream.firstWhere(
          (state) =>
              state is ProjectAccessLoaded || state is ProjectAccesssError,
        );
        accessBloc.add(FetchProjectAccess(loginUserId, projectId));
        final state = await response;
        if (!mounted) return;
        if (state is! ProjectAccessLoaded ||
            state.projectAccess == null ||
            !state.projectAccess!.status) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Unable to load project access. Please try again.'),
            ),
          );
          return;
        }
        access = state.projectAccess;
        final tasks = access!.result;
        final hasRecordsTask = tasks.any((task) =>
            task.taskType.trim().toUpperCase() ==
            ProjectAccessConstants.viewCompanyRecords);
        final hasOtherAccess = tasks.any((task) =>
            task.isEnabled &&
            task.taskType.trim().toUpperCase() !=
                ProjectAccessConstants.viewCompanyRecords);
        if (hasRecordsTask && !hasOtherAccess) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No project setup options are available for your access.'),
            ),
          );
          return;
        }
      }
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => ProjectSetupPage(
            projectId: project.projectId,
            projectMobile: project.createdByMobNo,
            companyId: project.companyId,
            projectName: project.projectName,
            companyName: project.companyName,
            tradeName: project.tradeName,
            createdById: project.createdById,
            createdByName: project.createdByName,
            showCompanyInSubtitle: false,
            projectAccess: access,
          ),
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to load project access. Please try again.'),
          ),
        );
      }
    } finally {
      await accessBloc?.close();
      if (mounted)
        setState(() {
          _loadingProjectAccess = false;
          _loadingProjectId = null;
        });
    }
  }

  @override
  void dispose() {
    _projectBloc.close();
    super.dispose();
  }

  Text _text(String value, double size, {Color? color, bool bold = false}) =>
      Text(
        value,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: size * 0.9,
          color: color ?? context.appColors.textPrimary,
          fontWeight: bold ? FontWeight.w500 : FontWeight.w500,
        ),
      );

  Widget _panel({required Widget child, VoidCallback? onTap}) => Material(
    color: context.appColors.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: BorderSide(color: context.appColors.border, width: .7),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(onTap: onTap, child: child),
  );

  Widget _shortcut(
    IconData icon,
    String label, {
    VoidCallback? onTap,
    bool chevron = false,
  }) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      child: Row(
        children: [
          Icon(icon, color: context.appColors.textSecondary, size: 22),
          const SizedBox(width: 10),
          Expanded(child: _text(label, 14, bold: true)),
          if (chevron)
            Icon(
              Icons.chevron_right,
              color: context.appColors.textSecondary,
              size: 18,
            ),
        ],
      ),
    ),
  );

  Widget _buildHeaderActions() => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      if (context.read<AppThemeController?>() case final controller?)
        Tooltip(
          message: 'White theme',
          child: Switch(
            value: WhiteAppTheme.isEnabled(context),
            onChanged: controller.setWhiteTheme,
          ),
        ),
      const SizedBox(width: 8),
      IconButton(
        tooltip: 'Profile',
        onPressed: () => context.push(AppRouter.profile),
        style: IconButton.styleFrom(
          side: BorderSide(color: context.appColors.textSecondary),
          foregroundColor: context.appColors.textSecondary,
        ),
        icon: const Icon(Icons.person_outline, size: 26),
      ),
    ],
  );

  // void _showInvitations() {
  //   Navigator.of(context).push<void>(
  //     MaterialPageRoute<void>(builder: (_) => const InvitationsPage()),
  //   );
  // }

  Future<void> _newProject() async {
    // final userId = await sl<SecureStorage>().getUserId();
    final project = await Navigator.of(context, rootNavigator: true)
        .push<SubmittedProject>(
          MaterialPageRoute<SubmittedProject>(
            builder: (_) => const NewProjectPage(),
          ),
        );
    if (mounted && project != null) {
      _projectBloc.add(FetchProjectsEvent(userId));
      if (project.projectType.trim().toLowerCase() != 'personal') {
        openCreatedProjectSetup(
          Navigator.of(context),
          project,
        );
      }
    }
  }

  Widget _buildProjects() => BlocBuilder<ProjectBloc, ProjectState>(
    bloc: _projectBloc,
    builder: (context, state) {
      if (state is ProjectInitial || state is ProjectLoading) {
        return const Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: CircularProgressIndicator()),
        );
      }
      if (state is ProjectError) {
        return Column(
          children: [
            _text(state.message, 14, color: context.appColors.textSecondary),
            TextButton(
              onPressed: () => _projectBloc.add(FetchProjectsEvent(userId)),
              child: const Text('Retry'),
            ),
          ],
        );
      }
      if (state is! ProjectLoaded) return const SizedBox.shrink();
      final query = _query.trim().toLowerCase();
      final projects = state.projects
          .where(
            (project) =>
                (_category == 'All' ||
                    project.projectType.toLowerCase() ==
                        _category.toLowerCase()) &&
                (project.projectName.toLowerCase().contains(query) ||
                    project.companyName.toLowerCase().contains(query)),
          )
          .toList();
      if (projects.isEmpty) {
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: _text(
              'No projects found',
              14,
              color: context.appColors.textSecondary,
            ),
          ),
        );
      }
      return Column(
        children: [
          for (final project in projects)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _panel(
                onTap: project.projectType.trim().toLowerCase() == 'business'
                    ? () => _openProject(project)
                    : null,
                // onTap: () => Navigator.of(context).push<void>(
                //   MaterialPageRoute<void>(
                //     builder: (_) =>
                //         StartWorkPage(onStartWork: widget.onStartWork),
                //   ),
                // ),
                // onTap: () => context.push(
                //   Uri(
                //     path: AppRouter.projectHome,
                //     queryParameters: {
                //       'projectName': project.projectName,
                //       'projectType': project.projectType,
                //       'projectId': project.projectId,
                //       'companyId': project.companyId,
                //       'companyName': project.companyName,
                //     },
                //   ).toString(),
                // ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _text(project.projectName, 17, bold: true),
                            const SizedBox(height: 3),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: context.appColors.border,
                                ),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: _text(
                                project.projectType,
                                11,
                                color: context.appColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (project.projectType.trim().toLowerCase() ==
                          'business') ...[
                        const SizedBox(width: 10),
                        if (_loadingProjectId == project.projectId.trim())
                          SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: context.appColors.primary,
                            ),
                          )
                        else
                          Icon(
                            Icons.chevron_right,
                            color: context.appColors.textSecondary,
                            size: 24,
                          ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.appColors.background,
    appBar: CustomAppBar(
      title: 'Dropline · Site',
      titleWidget: Image.asset(
        WhiteAppTheme.isEnabled(context)
            ? 'assets/images/app_logo-light.jpeg'
            : 'assets/images/app_logo-dark.png',
        height: 36,
        fit: BoxFit.contain,
        semanticLabel: 'Dropline Site',
      ),
      height: 56,
      showBackButton: false,
      actions: [_buildHeaderActions()],
    ),
    body: SafeArea(
      top: false,
      child: RefreshIndicator(
        onRefresh: _loadUserAndFetchProjects,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: _text('My workspace', 22, bold: true)),
                  // TextButton.icon(
                  //   onPressed: _showInvitations,
                  //   icon: const Icon(Icons.mail_outline, size: 23),
                  //   label: const Text('Invites'),
                  //   style: TextButton.styleFrom(
                  //     foregroundColor: context.appColors.textSecondary,
                  //     padding: const EdgeInsets.symmetric(horizontal: 4),
                  //   ),
                  // ),
                ],
              ),
              const SizedBox(height: 12),
              _panel(
                onTap: () =>Navigator.of(context).push<void>(
                            MaterialPageRoute<void>(
                              builder: (_) => const MyMoneyPage(),
                            ),
                          ),
                
                //  context.push(
                //   AppRouter.myMoney,
                //   // onTap: () => Navigator.of(context).push<void>(
                //   //   MaterialPageRoute<void>(
                //   //     builder: (_) =>
                //   //         StartWorkPage(onStartWork: widget.onStartWork),
                //   //   ),
                // ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.work_outline,
                        size: 26,
                        color: context.appColors.textSecondary,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _text('My work, My Money', 18, bold: true),
                            const SizedBox(height: 3),
                            _text(
                              'Shifts, rates & payments',
                              14,
                              color: context.appColors.textSecondary,
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.chevron_right,
                        color: context.appColors.textSecondary,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _panel(
                child: IntrinsicHeight(
                  child: Row(
                    children: [
                      Expanded(
                        child: _shortcut(
                          Icons.badge_outlined,
                          'Dropline card',
                          chevron: true,
                          onTap: () => Navigator.of(context).push<void>(
                            MaterialPageRoute<void>(
                              builder: (_) => const DroplineCard(),
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: VerticalDivider(
                          width: 1,
                          color: context.appColors.border,
                        ),
                      ),
                      Expanded(
                        child: _shortcut(
                          Icons.workspace_premium_outlined,
                          'Certificates',
                          chevron: true,
                          onTap: () => Navigator.of(context).push<void>(
                            MaterialPageRoute<void>(
                              builder: (_) => const CertificatesPage(),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // const SizedBox(height: 12),
              // Row(
              //   children: [
              //     Expanded(
              //       child: _panel(
              //         child: _shortcut(Icons.article_outlined, 'Reports'),
              //       ),
              //     ),
              //     const SizedBox(width: 12),
              //     Expanded(
              //       child: _panel(
              //         child: _shortcut(Icons.account_tree_outlined, 'Handovers'),
              //       ),
              //     ),
              //   ],
              // ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(child: _text('My projects', 20, bold: true)),
                  PopupMenuButton<String>(
                    tooltip: 'Filter projects',
                    initialValue: _category,
                    color: context.appColors.surface,
                    onSelected: (value) => setState(() => _category = value),
                    itemBuilder: (_) => [
                      for (final category in ['All', 'Business', 'Personal'])
                        CheckedPopupMenuItem(
                          value: category,
                          checked: _category == category,
                          child: _text(category, 14),
                        ),
                    ],
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          _text(
                            _category,
                            14,
                            color: context.appColors.textSecondary,
                          ),
                          Icon(
                            Icons.expand_more,
                            size: 18,
                            color: context.appColors.textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ),
                  IconButton.outlined(
                    tooltip: 'Search projects',
                    onPressed: () => setState(() {
                      _showSearch = !_showSearch;
                      if (!_showSearch) _query = '';
                    }),
                    icon: Icon(_showSearch ? Icons.close : Icons.search),
                    style: IconButton.styleFrom(
                      foregroundColor: context.appColors.textSecondary,
                      side: BorderSide(color: context.appColors.textSecondary),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _newProject,
                    style: FilledButton.styleFrom(
                      backgroundColor: context.appColors.buttonPrimary,
                      foregroundColor: context.appColors.buttonText,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      minimumSize: const Size(0, 40),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text(
                      '+ New',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
              if (_showSearch) ...[
                const SizedBox(height: 10),
                TextField(
                  autofocus: true,
                  onChanged: (value) => setState(() => _query = value),
                  style: TextStyle(color: context.appColors.textPrimary),
                  decoration: InputDecoration(
                    hintText: 'Search projects',
                    hintStyle: TextStyle(
                      color: context.appColors.textSecondary,
                    ),
                    prefixIcon: Icon(
                      Icons.search,
                      color: context.appColors.textSecondary,
                    ),
                    filled: true,
                    fillColor: context.appColors.inputBackground,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: context.appColors.border),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 10),
              _buildProjects(),
            ],
          ),
        ),
      ),
    ),
  );
}
