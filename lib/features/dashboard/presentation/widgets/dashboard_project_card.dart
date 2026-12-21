import 'package:dropline/core/di/global_di.dart';
import 'package:dropline/core/secure_storage/secure_storage.dart';
import 'package:dropline/core/theme/app_theme.dart';
import 'package:dropline/core/theme/appcolors.dart';

import 'package:dropline/features/dashboard/domain/entity/project_entity.dart';
import 'package:dropline/features/me/presentation/bloc/project_bloc.dart';
import 'package:dropline/features/me/presentation/bloc/project_event.dart';
import 'package:dropline/features/me/presentation/bloc/project_state.dart';
import 'package:dropline/features/newproject/domain/entity/project_submission.dart';
import 'package:dropline/features/newproject/domain/usecase/submit_project_usecase.dart';
import 'package:dropline/features/newproject/presentation/pages/new_project.dart';
import 'package:flutter/material.dart';
import 'package:dropline/core/theme/app_text_styles.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

// ======================================================
// PROJECT SELECTOR ON DASHBOARD
// ======================================================

class DashboardProjectCard extends StatefulWidget {
  final ProjectEntity? selectedProject;
  final ValueChanged<ProjectEntity>? onProjectSelected;
  final VoidCallback? onRemoveProject;
  final bool showError;

  const DashboardProjectCard({
    super.key,
    this.selectedProject,
    this.onProjectSelected,
    this.onRemoveProject,
    this.showError = false,
  });

  @override
  State<DashboardProjectCard> createState() => _DashboardProjectCardState();
}

class _DashboardProjectCardState extends State<DashboardProjectCard> {
  bool _isOpening = false;
  final List<ProjectEntity> _addedProjects = [];
  late final ProjectBloc _projectBloc;
  @override
  void initState() {
    super.initState();
    _projectBloc = sl<ProjectBloc>();
  }

  @override
  void dispose() {
    _projectBloc.close();
    super.dispose();
  }

  Future<void> _openProjectPicker() async {
    if (_isOpening) return;

    setState(() => _isOpening = true);

    try {
      final navigator = Navigator.of(context);
      SubmittedProject? createdProject;
      final route = ModalBottomSheetRoute<ProjectEntity>(
        isScrollControlled: true,
        useSafeArea: true,
        capturedThemes: InheritedTheme.capture(
          from: context,
          to: navigator.context,
        ),
        backgroundColor: context.surfaceColor(AppColors.sheetBackground),
        modalBarrierColor: AppColors.black.withValues(alpha: 0.65),
        barrierLabel: MaterialLocalizations.of(
          context,
        ).modalBarrierDismissLabel,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        builder: (sheetContext) {
          return BlocProvider.value(
            value: _projectBloc,
            child: _ProjectBottomSheet(
              addedProjects: _addedProjects,
              onCreated: (project) => createdProject = project,
            ),
          );
        },
      );
      final selectedProject = await navigator.push(route);
      await route.completed;

      if (!mounted) return;

      if (selectedProject != null) {
        widget.onProjectSelected?.call(selectedProject);
        final created = createdProject;
        if (created != null &&
            created.projectType.trim().toLowerCase() != 'personal') {
          openCreatedProjectSetup(navigator, created);
        }
      }
    } finally {
      if (mounted) {
        setState(() => _isOpening = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final project = widget.selectedProject;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Project',
          style: context
              .themedText(AppTextStyles.bodyMedium)
              .copyWith(color: context.mutedColor(const Color(0xFFADC6D9))),
        ),

        const SizedBox(height: 10),

        Material(
          color: AppColors.transparent,
          child: InkWell(
            onTap: _openProjectPicker,
            borderRadius: BorderRadius.circular(26),
            child: Container(
              constraints: const BoxConstraints(minHeight: 76),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                gradient: context.themedGradient(
                  const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFF304F64), Color(0xFF203B4F)],
                  ),
                  white: WhiteAppTheme.surface,
                ),
                borderRadius: BorderRadius.circular(26),
                border: Border.all(
                  color: widget.showError
                      ? Colors.redAccent
                      : context.borderColor(AppColors.border),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          project?.projectName ?? 'Select project',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context
                              .themedText(AppTextStyles.bodyLarge)
                              .copyWith(
                                color: project == null
                                    ? context.mutedColor(
                                        AppColors.textSecondary,
                                      )
                                    : context.foregroundColor(
                                        AppColors.textPrimary,
                                      ),
                              ),
                        ),
                        if (project != null) ...[
                          Text(
                            project.projectType,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context
                                .themedText(AppTextStyles.bodySmall)
                                .copyWith(
                                  fontSize: 11,
                                  color: context.mutedColor(
                                    const Color(0xFFADC6D9),
                                  ),
                                ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: context.mutedColor(AppColors.textSecondary),
                    size: 22,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ======================================================
// PROJECT BOTTOM SHEET
// ======================================================

class _ProjectBottomSheet extends StatefulWidget {
  final List<ProjectEntity> addedProjects;

  final ValueChanged<SubmittedProject> onCreated;

  const _ProjectBottomSheet({
    required this.addedProjects,
    required this.onCreated,
  });

  @override
  State<_ProjectBottomSheet> createState() => _ProjectBottomSheetState();
}

class _ProjectBottomSheetState extends State<_ProjectBottomSheet> {
  final TextEditingController _projectController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();

  final FocusNode _projectFocusNode = FocusNode();

  String userId = '';
  late final ProjectBloc _projectBloc;
  @override
  void initState() {
    super.initState();
    _projectBloc = context.read<ProjectBloc>();
    _loadUserAndFetchProjects();
  }

  Future<void> _loadUserAndFetchProjects() async {
    userId = (await sl<SecureStorage>().getUserId()).trim();
    if (!mounted) return;
    _projectBloc.add(FetchProjectsEvent(userId));
  }

  bool _showAddProject = false;
  bool _showSearch = false;
  bool _isSubmitting = false;
  String? _submissionError;
  String _searchQuery = '';
  String _projectType = 'Personal';
  bool _projectValidationAttempted = false;

  bool get _projectInvalid =>
      _projectValidationAttempted && _projectController.text.trim().isEmpty;

  @override
  void dispose() {
    _projectController.dispose();
    _searchController.dispose();
    _projectFocusNode.dispose();
    super.dispose();
  }

  void _openAddProject() {
    setState(() {
      _showAddProject = true;
      _showSearch = false;
      _searchQuery = '';
      _searchController.clear();
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _projectFocusNode.requestFocus();
      }
    });
  }

  void _closeAddProject() {
    _projectFocusNode.unfocus();
    _projectController.clear();

    setState(() {
      _showAddProject = false;
      _projectValidationAttempted = false;
      _submissionError = null;
    });
  }

  void _selectProject(ProjectEntity project) {
    _projectFocusNode.unfocus();
    Navigator.of(context).pop(project);
  }

  Future<void> _submitPersonalProject() async {
    if (_isSubmitting) return;

    final projectName = _projectController.text.trim();
    if (projectName.isEmpty) {
      setState(() => _projectValidationAttempted = true);
      _projectFocusNode.requestFocus();
      return;
    }

    _projectFocusNode.unfocus();
    setState(() {
      _isSubmitting = true;
      _submissionError = null;
    });
    var sheetClosing = false;
    try {
      final userId = await sl<SecureStorage>().getUserId();
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
      if (userId.trim().isEmpty) {
        _showSubmissionError('Sign in to create a project.');
        return;
      }

      final response = await sl<SubmitProjectUsecase>()(
        ProjectSubmission(
          userId: userId,
          projectType: 'Personal',
          projectName: projectName,
        ),
      );
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;

      if (!response.status) {
        _showSubmissionError(
          response.message.isEmpty
              ? 'Could not create project.'
              : response.message,
        );
        return;
      }
      if (response.result.isEmpty ||
          response.result.first.projectId.trim().isEmpty) {
        _showSubmissionError('The server did not return the new project ID.');
        return;
      }

      sheetClosing = true;
      final created = response.result.first;
      _selectSubmittedProject(
        SubmittedProject(
          projectId: created.projectId,
          projectName: created.projectName,
          projectType: 'Personal',
          companyId: created.companyId,
          companyName: created.companyName,
        ),
      );
    } catch (_) {
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        _showSubmissionError('Could not create project. Please try again.');
      }
    } finally {
      if (mounted && !sheetClosing) setState(() => _isSubmitting = false);
    }
  }

  void _showSubmissionError(String message) {
    setState(() => _submissionError = message);
  }

  void _selectSubmittedProject(SubmittedProject result) {
    final project = ProjectEntity(
      projectId: result.projectId,
      projectName: result.projectName,
      projectType: result.projectType,
    );
    widget.addedProjects.add(project);
    widget.onCreated(result);
    _selectProject(project);
  }

  List<ProjectEntity> _filterProjects(List<ProjectEntity> projects) {
    final seenIds = <String>{};
    return projects.where((project) {
      final id = project.projectId.trim();
      if (id.isNotEmpty && !seenIds.add(id)) return false;
      return _searchQuery.isEmpty ||
          project.projectName.toLowerCase().contains(_searchQuery) ||
          id.toLowerCase().contains(_searchQuery);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.sizeOf(context).height;
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: keyboardInset),
      child: SizedBox(
        height: (screenHeight * 0.75 - keyboardInset).clamp(
          0.0,
          double.infinity,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.max,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // DRAG HANDLE
              Center(
                child: Container(
                  width: 54,
                  height: 5,
                  decoration: BoxDecoration(
                    color: context.mutedColor(AppColors.sheetHandle),
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // TITLE + ADD BUTTON
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Select project',
                          style: TextStyle(
                            color: context.foregroundColor(
                              AppColors.textPrimary,
                            ),
                            fontSize: 25,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'Personal and Business projects',
                          style: TextStyle(
                            color: context.mutedColor(AppColors.textSecondary),
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),

                  if (!_showAddProject) ...[
                    IconButton(
                      tooltip: _showSearch ? 'Close search' : 'Search projects',
                      onPressed: () {
                        setState(() {
                          _showSearch = !_showSearch;
                          if (!_showSearch) {
                            _searchController.clear();
                            _searchQuery = '';
                            FocusScope.of(context).unfocus();
                          }
                        });
                      },
                      icon: Icon(
                        _showSearch
                            ? Icons.close_rounded
                            : Icons.search_rounded,
                        color: context.linkColor(AppColors.iconColor),
                      ),
                    ),
                    const SizedBox(width: 4),
                  ],
                  Material(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      onTap: _isSubmitting
                          ? null
                          : (_showAddProject
                                ? _closeAddProject
                                : _openAddProject),
                      borderRadius: BorderRadius.circular(12),
                      child: SizedBox(
                        width: 42,
                        height: 42,
                        child: Icon(
                          _showAddProject
                              ? Icons.close_rounded
                              : Icons.add_rounded,
                          color: AppColors.primaryText,
                          size: 25,
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 22),

              // ADD PROJECT FIELD
              if (_showAddProject) ...[
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: context.surfaceColor(AppColors.inputBackground),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: context.borderColor(AppColors.border),
                    ),
                  ),
                  child: Row(
                    children: [
                      _buildProjectTypeTab('Personal'),
                      const SizedBox(width: 4),
                      _buildProjectTypeTab('Business'),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _buildAddProjectField(),
                if (_submissionError case final error?) ...[
                  const SizedBox(height: 8),
                  Text(error, style: const TextStyle(color: Colors.redAccent)),
                ],
                const SizedBox(height: 15),
              ],

              // SEARCH EXISTING PROJECTS
              if (!_showAddProject && _showSearch) ...[
                _buildSearchField(),
                const SizedBox(height: 16),
              ],

              // PROJECT LIST FROM API
              Flexible(child: _buildProjectList()),

              const SizedBox(height: 22),

              // CANCEL BUTTON
              SizedBox(
                height: 53,
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: context.foregroundColor(
                      AppColors.textPrimary,
                    ),
                    side: BorderSide(
                      color: context.borderColor(AppColors.border),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ======================================================
  // SEARCH TEXTFIELD
  // ======================================================

  Widget _buildSearchField() {
    return SizedBox(
      height: 47,
      child: TextField(
        controller: _searchController,
        autofocus: true,
        style: TextStyle(
          color: context.foregroundColor(AppColors.textPrimary),
          fontSize: 13,
        ),
        cursorColor: AppColors.primary,
        onChanged: (value) {
          setState(() {
            _searchQuery = value.trim().toLowerCase();
          });
        },
        decoration: InputDecoration(
          hintText: 'Search project',
          hintStyle: TextStyle(color: context.mutedColor(AppColors.hintText)),
          prefixIcon: Icon(
            Icons.search_rounded,
            color: context.linkColor(AppColors.iconColor),
            size: 20,
          ),
          filled: true,
          fillColor: context.surfaceColor(AppColors.inputBackground),
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: BorderSide(
              color: context.borderColor(AppColors.border),
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: BorderSide(
              color: context.accentColor(AppColors.primary),
            ),
          ),
        ),
      ),
    );
  }

  // ======================================================
  // MANUAL PROJECT INPUT
  // ======================================================

  Future<void> _selectProjectType(String type) async {
    if (type != 'Business') {
      setState(() => _projectType = type);
      return;
    }

    _projectFocusNode.unfocus();
    final result = await Navigator.of(context).push<SubmittedProject>(
      MaterialPageRoute<SubmittedProject>(
        builder: (_) => const NewProjectPage(showProjectTypeSelector: false),
      ),
    );
    if (!mounted || result == null) return;

    _selectSubmittedProject(result);
  }

  Widget _buildProjectTypeTab(String type) {
    final isSelected = _projectType == type;

    return Expanded(
      child: Semantics(
        selected: isSelected,
        button: true,
        child: Material(
          color: AppColors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: _isSubmitting ? null : () => _selectProjectType(type),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              alignment: Alignment.center,
              constraints: const BoxConstraints(minHeight: 44),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.primary.withValues(alpha: 0.12)
                    : AppColors.transparent,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isSelected
                      ? AppColors.primary.withValues(alpha: 0.45)
                      : AppColors.transparent,
                ),
              ),
              child: Text(
                type,
                style: TextStyle(
                  color: isSelected
                      ? context.accentColor(AppColors.primary)
                      : context.mutedColor(AppColors.textSecondary),
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAddProjectField() {
    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: 49,
            child: TextField(
              controller: _projectController,
              readOnly: _isSubmitting,
              focusNode: _projectFocusNode,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submitPersonalProject(),
              onChanged: (_) => setState(() {}),
              style: TextStyle(
                color: context.foregroundColor(AppColors.textPrimary),
                fontSize: 14,
              ),
              cursorColor: AppColors.primary,
              decoration: InputDecoration(
                hintText: 'Enter Personal Project name',
                hintStyle: TextStyle(
                  color: context.mutedColor(AppColors.hintText),
                ),
                filled: true,
                fillColor: context.surfaceColor(AppColors.inputBackground),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: _projectInvalid
                        ? Colors.redAccent
                        : context.borderColor(AppColors.border),
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: _projectInvalid
                        ? Colors.redAccent
                        : context.accentColor(AppColors.primary),
                  ),
                ),
              ),
            ),
          ),
        ),

        const SizedBox(width: 10),

        SizedBox(
          height: 49,
          child: ElevatedButton(
            onPressed: _isSubmitting ? null : _submitPersonalProject,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.primaryText,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              _isSubmitting ? 'Adding…' : 'Add',
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
        ),
      ],
    );
  }

  // ======================================================
  // PROJECT LIST USING EXISTING DASHBOARD BLOC
  // ======================================================

  Widget _buildProjectList() {
    return BlocBuilder<ProjectBloc, ProjectState>(
      builder: (context, state) {
        if (state is ProjectLoading) {
          return Center(
            child: CircularProgressIndicator(
              color: context.accentColor(AppColors.primary),
            ),
          );
        }

        if (state is ProjectError) {
          return _buildErrorState(state.message);
        }

        if (state is! ProjectLoaded) {
          return Center(
            child: Text(
              'Loading projects...',
              style: TextStyle(
                color: context.mutedColor(AppColors.textSecondary),
              ),
            ),
          );
        }

        final projects = _filterProjects([
          ...state.projects.map(
            (project) => ProjectEntity(
              projectId: project.projectId,
              projectName: project.projectName,
              projectType: project.projectType,
            ),
          ),
          ...widget.addedProjects,
        ]);

        if (projects.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 25),
              child: Text(
                _searchQuery.isNotEmpty
                    ? 'No matching projects found'
                    : 'No projects available',
                style: TextStyle(
                  color: context.mutedColor(AppColors.textSecondary),
                  fontSize: 13,
                ),
              ),
            ),
          );
        }

        return ListView.separated(
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          itemCount: projects.length,
          separatorBuilder: (_, _) => const SizedBox(height: 11),
          itemBuilder: (context, index) {
            final project = projects[index];

            return _buildProjectItem(project);
          },
        );
      },
    );
  }

  // ======================================================
  // SINGLE PROJECT ITEM
  // ======================================================

  Widget _buildProjectItem(ProjectEntity project) {
    return Material(
      color: AppColors.transparent,
      child: InkWell(
        onTap: _isSubmitting ? null : () => _selectProject(project),
        borderRadius: BorderRadius.circular(15),
        child: Container(
          constraints: const BoxConstraints(minHeight: 65),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          decoration: BoxDecoration(
            color: context.surfaceColor(AppColors.cardBackground),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: context.borderColor(AppColors.border)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      project.projectName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: context.foregroundColor(AppColors.textPrimary),
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      project.projectType,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: context.mutedColor(AppColors.textSecondary),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),

              Text(
                'Select',
                style: TextStyle(
                  color: context.accentColor(AppColors.primary),
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ======================================================
  // ERROR STATE
  // ======================================================

  Widget _buildErrorState(String message) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: AppColors.error,
            size: 30,
          ),
          const SizedBox(height: 10),
          Text(
            message.isNotEmpty ? message : 'Unable to load projects',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: context.mutedColor(AppColors.textSecondary),
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 12),
          TextButton.icon(
            onPressed: () {
              context.read<ProjectBloc>().add(FetchProjectsEvent(userId));
            },
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Retry'),
            style: TextButton.styleFrom(
              foregroundColor: context.accentColor(AppColors.primary),
            ),
          ),
        ],
      ),
    );
  }
}
