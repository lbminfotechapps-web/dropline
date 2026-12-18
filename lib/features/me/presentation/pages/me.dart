import 'dart:async';

import 'package:dropline/core/secure_storage/secure_storage.dart';
import 'package:dropline/core/theme/appcolors.dart';
import 'package:dropline/core/theme/app_theme.dart';
import 'package:dropline/features/project_setup/presentation/pages/project_setup_pages.dart';

import '../../domain/entities/project_entity.dart';
import 'package:dropline/features/certificate/presentation/pages/dropline_card.dart';
import 'package:dropline/core/utility/widgets/appbar.dart';
import 'package:dropline/features/companies/presentation/invitation_ready.dart';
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
  static const _background = Color(0xFF092A3B);
  static const _surface = Color(0xFF0D3042);
  static const _border = Color(0xFF31576B);
  static const _muted = Color(0xFF8EB5C9);
  static const _primaryAccent = AppColors.primary;
  String _category = 'All';
  String _query = '';
  String _language = 'English';
  bool _showSearch = false;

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

  Future<void> _openSentInvitations() async {
    final state = _projectBloc.state;
    if (state is! ProjectLoaded || state.projects.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Load a project to view invitations.')),
      );
      return;
    }
    final ProjectEntity? project;
    if (state.projects.length == 1) {
      project = state.projects.first;
    } else {
      project = await showModalBottomSheet<ProjectEntity>(
        context: context,
        backgroundColor: context.surfaceColor(_surface),
        builder: (context) => SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              ListTile(
                title: Text(
                  'Select project',
                  style: TextStyle(
                    color: context.foregroundColor(Colors.white),
                  ),
                ),
              ),
              for (final project in state.projects)
                ListTile(
                  title: Text(
                    project.projectName,
                    style: TextStyle(
                      color: context.foregroundColor(Colors.white),
                    ),
                  ),
                  onTap: () => Navigator.of(context).pop(project),
                ),
            ],
          ),
        ),
      );
    }
    final selectedProject = project;
    if (!mounted || selectedProject == null) return;
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => InvitationReadyPage(
          returnToMe: false,
          projectId: selectedProject.projectId,
          projectName: selectedProject.projectName,
          companyName: selectedProject.companyName,
        ),
      ),
    );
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
          color: color ?? context.foregroundColor(const Color(0xFFF0F4FC)),
          fontWeight: bold ? FontWeight.w500 : FontWeight.w500,
        ),
      );

  Widget _panel({required Widget child, VoidCallback? onTap}) => Material(
    color: context.surfaceColor(_surface),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: BorderSide(color: context.borderColor(_border), width: .7),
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
          Icon(icon, color: context.mutedColor(_muted), size: 22),
          const SizedBox(width: 10),
          Expanded(child: _text(label, 14, bold: true)),
          if (chevron)
            Icon(
              Icons.chevron_right,
              color: context.mutedColor(_muted),
              size: 18,
            ),
        ],
      ),
    ),
  );

  Widget _buildHeaderActions() => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      PopupMenuButton<String>(
        tooltip: 'Choose language',
        initialValue: _language,
        color: context.surfaceColor(_surface),
        onSelected: (value) => setState(() => _language = value),
        itemBuilder: (_) => [
          for (final language in ['English', 'Hindi'])
            CheckedPopupMenuItem<String>(
              value: language,
              checked: _language == language,
              child: _text(language, 14),
            ),
        ],
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _text(
                _language == 'English' ? 'EN' : 'HI',
                15,
                color: context.mutedColor(_muted),
                bold: true,
              ),
              const SizedBox(width: 3),
              Icon(
                Icons.expand_more,
                color: context.mutedColor(_muted),
                size: 20,
              ),
            ],
          ),
        ),
      ),
      const SizedBox(width: 8),
      IconButton(
        tooltip: 'Profile',
        onPressed: () => context.push(AppRouter.profile),
        style: IconButton.styleFrom(
          side: BorderSide(color: context.mutedColor(_muted)),
          foregroundColor: context.mutedColor(_muted),
        ),
        icon: const Icon(Icons.person_outline, size: 26),
      ),
    ],
  );

  void _showInvitations() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.backgroundColor(_background),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(
                Icons.send_outlined,
                color: context.mutedColor(_muted),
              ),
              title: _text('Sent invitations', 16),
              trailing: _text(
                '${widget.sentInvitationCount}',
                16,
                color: _primaryAccent,
              ),
              onTap: () {
                Navigator.pop(sheetContext);
                _openSentInvitations();
              },
            ),
            ListTile(
              leading: Icon(
                Icons.mark_email_unread_outlined,
                color: context.mutedColor(_muted),
              ),
              title: _text('Received invitations', 16),
              trailing: _text(
                '${widget.receivedInvitationCount}',
                16,
                color: _primaryAccent,
              ),
            ),
          ],
        ),
      ),
    );
  }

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
          Navigator.of(context, rootNavigator: true),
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
            _text(state.message, 14, color: context.mutedColor(_muted)),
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
              color: context.mutedColor(_muted),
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
                    ? () => Navigator.of(context).push<void>(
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
                          ),
                        ),
                      )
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
                                  color: context.borderColor(_border),
                                ),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: _text(
                                project.projectType,
                                11,
                                color: context.mutedColor(_muted),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (project.projectType.trim().toLowerCase() ==
                          'business') ...[
                        const SizedBox(width: 10),
                        Icon(
                          Icons.chevron_right,
                          color: context.mutedColor(_muted),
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
    backgroundColor: context.backgroundColor(_background),
    appBar: CustomAppBar(
      title: 'Dropline · Site',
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
                  TextButton.icon(
                    onPressed: _showInvitations,
                    icon: const Icon(Icons.mail_outline, size: 23),
                    label: const Text('Invites'),
                    style: TextButton.styleFrom(
                      foregroundColor: context.mutedColor(_muted),
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _panel(
                onTap: () => context.push(
                  AppRouter.myMoney,
                  // onTap: () => Navigator.of(context).push<void>(
                  //   MaterialPageRoute<void>(
                  //     builder: (_) =>
                  //         StartWorkPage(onStartWork: widget.onStartWork),
                  //   ),
                ),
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
                        color: context.mutedColor(_muted),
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
                              color: context.mutedColor(_muted),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.chevron_right,
                        color: context.mutedColor(_muted),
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
                          color: context.borderColor(_border),
                        ),
                      ),
                      Expanded(
                        child: _shortcut(
                          Icons.workspace_premium_outlined,
                          'Certificates',
                          chevron: true,
                          onTap: () => context.push(AppRouter.certificateList),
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
                    color: context.surfaceColor(_surface),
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
                            color: context.mutedColor(_muted),
                          ),
                          Icon(
                            Icons.expand_more,
                            size: 18,
                            color: context.mutedColor(_muted),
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
                      foregroundColor: context.mutedColor(_muted),
                      side: BorderSide(color: context.mutedColor(_muted)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _newProject,
                    style: FilledButton.styleFrom(
                      backgroundColor: context.accentColor(_primaryAccent),
                      foregroundColor: WhiteAppTheme.isEnabled(context)
                          ? Colors.white
                          : AppColors.primaryText,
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
                  style: TextStyle(
                    color: context.foregroundColor(Colors.white),
                  ),
                  decoration: InputDecoration(
                    hintText: 'Search projects',
                    hintStyle: TextStyle(color: context.mutedColor(_muted)),
                    prefixIcon: Icon(
                      Icons.search,
                      color: context.mutedColor(_muted),
                    ),
                    filled: true,
                    fillColor: context.surfaceColor(_surface),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(
                        color: context.borderColor(_border),
                      ),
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
