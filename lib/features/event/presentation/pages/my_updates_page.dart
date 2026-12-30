import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:dropline/core/api_constant/api_client.dart';
import 'package:flutter/material.dart';
import 'package:dropline/core/theme/app_theme.dart';
import 'package:dropline/core/utility/widgets/appbar.dart';
import 'package:go_router/go_router.dart';
import 'package:dropline/core/router/app_router.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:dropline/features/companies/presentation/bloc/sub_company_bloc.dart';
import 'package:dropline/features/companies/presentation/bloc/sub_company_event.dart';
import 'package:dropline/features/companies/presentation/bloc/sub_company_state.dart';
import 'package:dropline/features/companies/domain/entities/invite_people_entity.dart';
import 'package:dropline/core/api_constant/dio_client.dart';
import 'package:dropline/features/event/data/datasources/record_share_datasource.dart';
import 'package:dropline/features/event/data/repositories/share_record_repo_imp.dart';
import 'package:dropline/features/event/domain/usecases/share_recording_usecases.dart';
import 'package:dropline/features/event/presentation/bloc/share_recording_bloc.dart';
import 'package:dropline/features/event/presentation/bloc/share_recording_event.dart';
import 'package:dropline/features/event/presentation/bloc/share_recording_state.dart';
import 'dart:convert';
import 'package:dropline/features/pdf_editor_page.dart';
import 'photo_editor_page.dart';

import 'package:dropline/core/di/global_di.dart';
import 'package:dropline/core/secure_storage/secure_storage.dart';
import 'package:dropline/features/event/data/repositories/event_draft_store.dart';
import 'package:dropline/features/event/data/repositories/remote_time_slot_records_repository.dart';
import 'package:dropline/features/event/domain/usecases/load_event_options.dart';
import 'package:dropline/features/event/domain/entities/time_slot_record.dart';
import 'package:dropline/features/event/domain/usecases/load_time_slot_records.dart';
import 'package:dropline/features/me/domain/usecases/get_projects_usecase.dart';
import 'package:dropline/features/me/presentation/bloc/project_bloc.dart';
import 'package:dropline/features/me/presentation/bloc/project_event.dart';
import 'package:dropline/features/me/presentation/bloc/project_state.dart';
import 'package:dropline/features/project_setup/presentation/pages/project_access_constants.dart';
import '../widgets/event_attachment_preview.dart';

class MyUpdatesPage extends StatefulWidget {
  const MyUpdatesPage({super.key, this.recordsLoader});

  final Future<List<EventDraftRecord>> Function()? recordsLoader;

  @override
  State<MyUpdatesPage> createState() => _MyUpdatesPageState();
}

class _MyUpdatesPageState extends State<MyUpdatesPage> {
  Color get _background => context.appColors.background;
  Color get _surface => context.appColors.surface;
  Color get _muted => context.appColors.textSecondary;
  Color get _border => context.appColors.border;
  Color get _accent => context.appColors.primary;
  final _store = EventDraftStore();
  List<EventDraftRecord> _records = [];
  bool _loading = true;
  String? _error;
  String? _selectedProject;
  Map<String, String> _apiProjects = const {};
  bool _loadingProjects = false;
  int _selectedType = 0;
  int _dateFilter = 3;
  String? _selectedArea;
  String? _selectedBuildingId;
  String? _selectedAreaKey;
  String? _selectedRoomId;
  Map<String, String> _areaIds = const {};
  String? _selectedCategory;
  String? _selectedCategoryId;
  String? _selectedEvent;
  String? _selectedEventId;
  bool _oldestFirst = false;
  bool _showAllRecords = false;
  int _tab = 0;
  bool _selecting = false;
  final Set<EventDraftRecord> _selectedRecords = {};
  SubCompanyBloc? _sharedPeopleBloc;
  Map<String, List<String>> _sent = {};
  String _peopleSearch = '';
  String? _sharingKey;
  int _loadVersion = 0;
  bool get _useRemoteRecords => widget.recordsLoader == null;

  int get _filterCount => [
    _selectedProject != null,
    _selectedArea != null,
    _selectedCategory != null,
    _selectedEvent != null,
    _dateFilter != 0,
    _oldestFirst,
    _showAllRecords,
  ].where((active) => active).length;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _loadSharedPeople() async {
    final bloc = _sharedPeopleBloc ??= sl<SubCompanyBloc>();
    try {
      final userId = (await sl<SecureStorage>().getUserId()).trim();
      if (!mounted || bloc.isClosed) return;
      if (userId.isEmpty) throw StateError('Please sign in again.');
      bloc.add(GetInvitePeopleEvent(loginUserId: userId, type: 'user-wise'));
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to load people. Please sign in again.'),
          ),
        );
    }
  }

  @override
  void dispose() {
    _sharedPeopleBloc?.close();
    super.dispose();
  }

  bool get _useApiProjects => sl.isRegistered<GetProjectsUseCase>();

  Map<String, String> get _projects => _useApiProjects
      ? _apiProjects
      : {
          for (final record in _records)
            if (record.projectName.trim().isNotEmpty)
              record.projectName.trim(): record.projectName.trim(),
        };

  Future<void> _refresh() async {
    await Future.wait([_load(), _loadProjects()]);
  }

  Future<void> _loadProjects() async {
    if (!_useApiProjects || _loadingProjects) return;
    setState(() {
      _loadingProjects = true;
    });
    try {
      final userId = await _filterUserId();
      if (!mounted) return;
      final projects = await sl<GetProjectsUseCase>()(userId);
      if (!mounted) return;
      setState(() {
        _apiProjects = {
          for (final project in projects)
            if (project.projectType.trim().toLowerCase() == 'business' &&
                project.projectId.trim().isNotEmpty &&
                project.projectName.trim().isNotEmpty)
              project.projectId.trim(): project.projectName.trim(),
        };
        if (!_apiProjects.containsKey(_selectedProject)) _selectProject(null);
      });
    } catch (_) {
      // Keep the existing project list if it cannot be refreshed.
    } finally {
      if (mounted) setState(() => _loadingProjects = false);
    }
  }

  void _selectProject(String? projectId) {
    _selectedProject = projectId;
    _showAllRecords = false;
    _selectedArea = null;
    _selectedBuildingId = null;
    _selectedAreaKey = null;
    _selectedRoomId = null;
    _selectedCategory = null;
    _selectedCategoryId = null;
    _selectedEvent = null;
    _selectedEventId = null;
  }

  Future<void> _load() async {
    final version = ++_loadVersion;
    if (_useRemoteRecords) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      List<EventDraftRecord> records;
      if (widget.recordsLoader != null) {
        records = await widget.recordsLoader!();
      } else {
        final login = await sl<SecureStorage>().readLoginResponse();
        if (!mounted || version != _loadVersion) return;
        _sharingKey = login == null || login.result.isEmpty
            ? null
            : 'record_shares_${login.result.first.userId}';
        records = login == null || login.result.isEmpty
            ? []
            : await _loadServerRecords(login.result.first.userId.trim());
      }
      if (_sharingKey != null) {
        final raw = (await SharedPreferences.getInstance()).getString(
          _sharingKey!,
        );
        if (raw != null) {
          final data = jsonDecode(raw) as Map<String, dynamic>;
          _sent = data.map(
            (key, value) => MapEntry(key, (value as List).cast<String>()),
          );
        }
      }
      if (!mounted || version != _loadVersion) return;
      setState(() {
        _records = records;
        _selectedRecords.clear();
        if (!_useApiProjects && !_projects.containsKey(_selectedProject)) {
          _selectProject(null);
        }
        _error = null;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || version != _loadVersion) return;
      setState(() {
        _error = 'Unable to load your records. Please retry.';
        _loading = false;
      });
    }
  }

  Future<List<EventDraftRecord>> _loadServerRecords(String userId) async {
    final projectId = _selectedProject ?? '';
    final categoryId = _selectedCategoryId ?? '';
    final eventId = _selectedEventId ?? '';
    final buildingId = _selectedBuildingId ?? '';
    final sortBy = _oldestFirst ? 'asc' : '';
    final date = switch (_dateFilter) {
      1 => 'todays',
      2 => 'yesterday',
      3 => '7_days',
      _ => '',
    };
    final load = sl<LoadTimeSlotRecords>();
    final records = await load(
      TimeSlotRecordsQuery(
        userId: userId,
        projectId: projectId,
        categoryId: categoryId,
        eventId: eventId,
        date: date,
        sortBy: sortBy,
        buildingId: buildingId,
        levelId: RegExp(r'/levels:([^/]+)').firstMatch(_selectedAreaKey ?? '')?.group(1) ?? '',
        apartmentId: RegExp(r'/apartments:([^/]+)').firstMatch(_selectedAreaKey ?? '')?.group(1) ?? '',
        roomId: _selectedRoomId ?? '',
        recordType: _showAllRecords ? 'All' : 'Self',
        inpunchId: '',
      ),
    );
    final seen = <String>{};
    return [
      for (final record in records)
        if (seen.add(record.id))
          EventDraftRecord(
            date: record.date,
            projectId: record.projectId,
            projectName: record.projectName,
            createdBy: record.createdBy,
            remoteRecordId: record.sourceId,
            companyName: record.subCompanyName,
            remoteUrl: record.fileUrl,
            areaEventDetails: record.areaEventDetails,
            item: EventDraftItem(
              id: record.id,
              type: switch (record.type) {
                TimeSlotRecordType.note => EventItemType.note,
                TimeSlotRecordType.photo => EventItemType.photo,
                TimeSlotRecordType.pdf => EventItemType.pdf,
                TimeSlotRecordType.audio => EventItemType.audio,
              },
              name: record.name,
              text: record.note,
              category: record.categoryId == '0' ? '' : record.categoryId,
              event: record.eventChoiceId == '0' ? '' : record.eventChoiceId,
            ),
          ),
    ];
  }

  String _recordProjectName(EventDraftRecord record) => record.projectId == null
      ? record.projectName
      : _projects[record.projectId] ??
            (record.projectName.trim().isNotEmpty
                ? record.projectName
                : 'Project ${record.projectId}');

  DateTime _day(DateTime date) => DateTime(date.year, date.month, date.day);

  List<EventDraftRecord> get _filtered => _matching(
    project: _selectedProject,
    area: _selectedArea,
    category: _selectedCategory,
    event: _selectedEvent,
    dateFilter: _dateFilter,
    oldestFirst: _oldestFirst,
  );

  List<EventDraftRecord> _matching({
    String? project,
    String? area,
    String? category,
    String? event,
    int dateFilter = 0,
    bool oldestFirst = false,
  }) {
    final today = _day(DateTime.now());
    final matches = _records.indexed.where((entry) {
      final record = entry.$2;
      if (project != null &&
          (record.projectId ?? record.projectName.trim()) !=
              (record.isRemote ? project : _projects[project])) {
        return false;
      }
      if (_selectedType == 1 && record.item.type != EventItemType.photo)
        return false;
      if (_selectedType == 2 &&
          record.item.type != EventItemType.note &&
          record.item.type != EventItemType.audio)
        return false;
      if (!record.isRemote) {
        if (area != null && record.item.area != area) return false;
        if (category != null && record.item.category != category) return false;
        if (event != null && record.item.event != event) return false;
      }
      final date = _day(record.date);
      return switch (dateFilter) {
        1 => date == today,
        2 => date == DateTime(today.year, today.month, today.day - 1),
        3 =>
          !date.isBefore(DateTime(today.year, today.month, today.day - 6)) &&
              !date.isAfter(today),
        _ => true,
      };
    }).toList();
    matches.sort((first, second) {
      final a = first.$2;
      final b = second.$2;
      final byDay = b.date.compareTo(a.date);
      final order = byDay != 0
          ? byDay
          : (b.createdAt ?? b.date).compareTo(a.createdAt ?? a.date);
      final bySourceOrder = first.$1.compareTo(second.$1);
      if (order == 0 && !a.isRemote) return bySourceOrder;
      final comparison = order == 0 ? bySourceOrder : order;
      return oldestFirst ? -comparison : comparison;
    });
    return [for (final entry in matches) entry.$2];
  }

  String _dayLabel(DateTime date) {
    final today = _day(DateTime.now());
    if (date == today) return 'Today';
    if (date == DateTime(today.year, today.month, today.day - 1)) {
      return 'Yesterday';
    }
    return DateFormat('EEEE, d MMM').format(date);
  }

  Future<String> _filterUserId() async {
    final userId = (await sl<SecureStorage>().getUserId()).trim();
    if (userId.isEmpty) throw StateError('Sign in to load filter options.');
    return userId;
  }

  Future<Map<String, String>> _loadAreas(String projectId) async {
    final areas = await sl<LoadEventOptions>().areas(
      await _filterUserId(),
      projectId,
    );
    if (!_useRemoteRecords) return {for (final area in areas) area.name: area.name};
    _areaIds = {for (final area in areas) area.key: area.id};
    final paths = <String, String>{};
    final result = <String, String>{};
    for (final area in areas) {
      final depth = area.key.split('/').where((part) => part.isNotEmpty).length;
      final label = switch (depth) {
        1 => 'Building',
        2 => 'Level',
        3 => 'Apartment',
        _ => 'Room',
      };
      final parent = paths[area.parentId];
      final path = '${parent == null ? '' : '$parent / '}$label: ${area.name}';
      paths[area.key] = path;
      result[area.key] = path;
    }
    return result;
  }

  Future<Map<String, String>> _loadCategories(String projectId) async {
    final categories = await sl<LoadEventOptions>().categories(
      await _filterUserId(),
      projectId,
    );
    return {for (final category in categories) category.id: category.name};
  }

  Future<Map<String, String>> _loadEvents(
    String projectId,
    String categoryId,
  ) async {
    final events = await sl<LoadEventOptions>().events(
      await _filterUserId(),
      projectId,
      categoryId,
    );
    return {
      for (final event in events)
        if (_useRemoteRecords) event.id: event.name else event.name: event.name,
    };
  }

  Future<void> _showFilters() async {
    var project = _selectedProject;
    var area = _selectedArea;
    var buildingId = _selectedBuildingId;
    var areaKey = _selectedAreaKey;
    var showAreaOptions = false;
    var category = _selectedCategory;
    var categoryId = _selectedCategoryId;
    var event = _selectedEvent;
    var eventId = _selectedEventId;
    var date = _dateFilter;
    var oldest = _oldestFirst;
    var showAllRecords = _showAllRecords;
    Future<bool> checkAccess(String? projectId) async {
      if (!_useRemoteRecords ||
          projectId == null ||
          !sl.isRegistered<ProjectBloc>())
        return false;
      ProjectBloc? bloc;
      try {
        final userId = await _filterUserId();
        bloc = sl<ProjectBloc>();
        final response = bloc.stream.firstWhere(
          (state) =>
              state is ProjectAccessLoaded || state is ProjectAccesssError,
        );
        bloc.add(FetchProjectAccess(userId, projectId));
        final state = await response;
        if (state is! ProjectAccessLoaded) return false;
        final access = state.projectAccess;
        return access != null &&
            access.status &&
            access.result.any(
              (task) =>
                  task.taskType.trim().toUpperCase() ==
                      ProjectAccessConstants.viewCompanyRecords &&
                  task.isEnabled,
            );
      } catch (_) {
        return false;
      } finally {
        await bloc?.close();
      }
    }

    var accessFuture = checkAccess(project);
    final useApiOptions =
        _useApiProjects && sl.isRegistered<LoadEventOptions>();
    Future<Map<String, String>>? areaRequest() =>
        useApiOptions && project != null ? _loadAreas(project!) : null;
    Future<Map<String, String>>? categoryRequest() =>
        useApiOptions && project != null ? _loadCategories(project!) : null;
    Future<Map<String, String>>? eventRequest() =>
        useApiOptions && project != null && categoryId != null
        ? _loadEvents(project!, categoryId!)
        : null;
    late var areaFuture = areaRequest();
    late var categoryFuture = categoryRequest();
    late var eventFuture = eventRequest();
    final applied = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: context.surfaceColor(Color(0xFF122C3B)),
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: _border),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, update) {
          Map<String, String> options(Iterable<String> values) => {
            for (final value in values.toSet().toList()..sort())
              if (value.isNotEmpty) value: value,
          };
          final projects = _projects;
          final scoped = _records.where(
            (r) => project == null || r.projectName.trim() == projects[project],
          );
          final areas = options(scoped.map((r) => r.item.area));
          final categories = options(scoped.map((r) => r.item.category));
          final events = options(
            scoped
                .where((r) => r.item.category == category)
                .map((r) => r.item.event),
          );
          if (!useApiOptions) {
            if (!areas.containsKey(area)) area = null;
            if (!categories.containsKey(category)) category = null;
            if (!events.containsKey(event)) event = null;
          }
          final count = _matching(
            project: project,
            area: area,
            category: category,
            event: event,
            dateFilter: date,
            oldestFirst: oldest,
          ).length;

          Widget field(
            String label,
            String value,
            Map<String, String> entries,
            ValueChanged<String>? changed,
          ) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: context.mutedColor(Color(0xFFBDD5E2)),
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: 6),
              DropdownButtonFormField<String>(
                key: ValueKey('$label:$value:${entries.keys.join(',')}'),
                initialValue: value,
                isExpanded: true,
                dropdownColor: context.surfaceColor(Color(0xFF122C3B)),
                style: TextStyle(
                  color: context.foregroundColor(Colors.white),
                  fontSize: 13,
                ),
                iconEnabledColor: context.foregroundColor(Colors.white),
                iconDisabledColor: context.foregroundColor(Colors.white),
                icon: Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: context.foregroundColor(Colors.white),
                  size: 20,
                ),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: context.surfaceColor(Color(0xFF102633)),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                  isDense: true,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(11),
                    borderSide: BorderSide(color: _border),
                  ),
                  disabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(11),
                    borderSide: BorderSide(color: _border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(11),
                    borderSide: BorderSide(color: _accent),
                  ),
                ),
                items: entries.entries
                    .map(
                      (e) => DropdownMenuItem(
                        value: e.key,
                        child: Text(
                          e.value,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: context.foregroundColor(Colors.white),
                          ),
                        ),
                      ),
                    )
                    .toList(),
                onChanged: changed == null
                    ? null
                    : (v) {
                        if (v != null) changed(v);
                      },
              ),
            ],
          );

          Widget optionsField({
            required String label,
            required String plural,
            required String? selected,
            required String? prerequisite,
            required Map<String, String> localOptions,
            required Future<Map<String, String>>? future,
            required VoidCallback retry,
            required void Function(String?, String?) onSelect,
          }) {
            Widget dropdown(Map<String, String> choices, String hint) => field(
              label,
              choices.containsKey(selected) ? selected! : '',
              {'': hint, ...choices},
              choices.isEmpty
                  ? null
                  : (value) => update(
                      () => onSelect(
                        value.isEmpty ? null : value,
                        choices[value],
                      ),
                    ),
            );

            final emptyHint = 'No $plural available';
            final anyHint = 'Any ${label.toLowerCase()}';
            if (prerequisite != null) return dropdown(const {}, prerequisite);
            if (!useApiOptions) {
              return dropdown(
                localOptions,
                localOptions.isEmpty ? emptyHint : anyHint,
              );
            }
            return FutureBuilder<Map<String, String>>(
              future: future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return dropdown(const {}, 'Loading $plural');
                }
                if (snapshot.hasError) {
                  final error = snapshot.error;
                  final message = switch (error) {
                    StateError(:final message) => message,
                    FormatException(:final message) => message,
                    _ =>
                      error.toString().startsWith('Exception: ')
                          ? error.toString().substring('Exception: '.length)
                          : 'Check your connection to the server and retry.',
                  };
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      dropdown(const {}, 'Unable to load $plural'),
                      Text(message, style: TextStyle(color: _muted)),
                      TextButton(
                        onPressed: () => update(retry),
                        child: Text('Retry $plural'),
                      ),
                    ],
                  );
                }
                final choices = snapshot.data ?? const <String, String>{};
                return dropdown(choices, choices.isEmpty ? emptyHint : anyHint);
              },
            );
          }

          return SafeArea(
            top: false,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.85,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(16, 0, 16, 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Filters',
                                  style: TextStyle(
                                    color: context.foregroundColor(
                                      Colors.white,
                                    ),
                                    fontSize: 24,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.8,
                                  ),
                                ),
                              ),
                              IconButton.outlined(
                                tooltip: 'Close filters',
                                onPressed: () => Navigator.pop(context),
                                style: IconButton.styleFrom(
                                  foregroundColor: _muted,
                                  side: BorderSide(color: _border),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(11),
                                  ),
                                ),
                                icon: Icon(Icons.close, size: 20),
                              ),
                            ],
                          ),
                          SizedBox(height: 12),
                          field(
                            'Project',
                            project ?? '',
                            {'': 'All projects', ...projects},
                            (v) => update(() {
                              project = v.isEmpty ? null : v;
                              showAllRecords = false;
                              accessFuture = checkAccess(project);
                              area = null;
                              buildingId = null;
                              areaKey = null;
                              showAreaOptions = false;
                              category = null;
                              categoryId = null;
                              event = null;
                              eventId = null;
                              areaFuture = areaRequest();
                              categoryFuture = categoryRequest();
                              eventFuture = null;
                            }),
                          ),
                          SizedBox(height: 10),
                          if (_useRemoteRecords && useApiOptions)
                            FutureBuilder<Map<String, String>>(
                              future: areaFuture,
                              builder: (context, snapshot) {
                                final paths = snapshot.data ?? const <String, String>{};
                                final hint = project == null
                                    ? 'Choose project first'
                                    : snapshot.connectionState == ConnectionState.waiting
                                        ? 'Loading areas'
                                        : snapshot.hasError
                                            ? 'Unable to load areas'
                                            : paths.isEmpty
                                                ? 'No areas available'
                                                : 'Any area';
                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Area', style: TextStyle(color: _muted, fontSize: 12, fontWeight: FontWeight.w700)),
                                    const SizedBox(height: 6),
                                    Builder(builder: (context) {
                                      final children = paths.entries.where((entry) {
                                        if (areaKey == null) {
                                          return entry.key.split('/').where((part) => part.isNotEmpty).length == 1;
                                        }
                                        return entry.key.startsWith('$areaKey/') &&
                                            !entry.key.substring(areaKey!.length + 1).contains('/');
                                      }).toList();
                                      void selectArea(String? key) {
                                        update(() {
                                          areaKey = key;
                                          buildingId = key == null ? null : RegExp(r'^/buildings:([^/]+)').firstMatch(key)?.group(1);
                                          area = paths[key];
                                        });
                                      }
                                      return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                          if (areaKey != null)
                                            IconButton(
                                              tooltip: 'Previous area level',
                                              icon: const Icon(Icons.arrow_back),
                                              onPressed: () {
                                                final index = areaKey!.lastIndexOf('/');
                                                selectArea(index <= 0 ? null : areaKey!.substring(0, index));
                                                update(() => showAreaOptions = true);
                                              },
                                            ),
                                          Expanded(child: Container(
                                            decoration: BoxDecoration(color: context.surfaceColor(const Color(0xFF102633)), border: Border.all(color: _border), borderRadius: BorderRadius.circular(11)),
                                            child: showAreaOptions && children.isNotEmpty
                                              ? ConstrainedBox(
                                                constraints: const BoxConstraints(maxHeight: 200),
                                                child: Material(
                                                  color: Colors.transparent,
                                                  child: ListView(
                                              shrinkWrap: true,
                                              children: [
                                                for (final child in children)
                                                  ListTile(
                                                    dense: true,
                                                    title: Text(child.value.split(' / ').last.split(': ').skip(1).join(': ')),
                                                    trailing: const Icon(Icons.chevron_right),
                                                    onTap: () {
                                                      final hasChildren = paths.keys.any((key) => key.startsWith('${child.key}/'));
                                                      update(() {
                                                        areaKey = child.key;
                                                        buildingId = RegExp(r'^/buildings:([^/]+)').firstMatch(child.key)?.group(1);
                                                        area = child.value;
                                                        showAreaOptions = hasChildren;
                                                      });
                                                    },
                                                  ),
                                              ],
                                                  ),
                                                ),
                                              )
                                              : InkWell(
                                                onTap: paths.isEmpty ? null : () => update(() => showAreaOptions = true),
                                                child: Padding(
                                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                                                  child: Row(children: [
                                                    Expanded(child: Text(paths[areaKey]?.split(' / ').last.split(': ').skip(1).join(': ') ?? hint, overflow: TextOverflow.ellipsis, style: TextStyle(color: context.foregroundColor(Colors.white), fontSize: 13))),
                                                    const Icon(Icons.keyboard_arrow_down_rounded),
                                                  ]),
                                                ),
                                              ),
                                          )),
                                      ]);
                                    }),
                                    if (snapshot.hasError)
                                      TextButton(
                                        onPressed: () => update(() => areaFuture = areaRequest()),
                                        child: const Text('Retry areas'),
                                      ),
                                  ],
                                );
                              },
                            )
                          else optionsField(
                            label: 'Area',
                            plural: 'areas',
                            selected: area,
                            prerequisite: project == null
                                ? 'Choose project first'
                                : null,
                            localOptions: areas,
                            future: areaFuture,
                            retry: () => areaFuture = areaRequest(),
                            onSelect: (id, name) {
                              areaKey = id;
                              buildingId = id == null
                                  ? null
                                  : RegExp(r'^/buildings:([^/]+)').firstMatch(id)?.group(1);
                              area = name;
                            },
                          ),
                          SizedBox(height: 10),
                          optionsField(
                            label: 'Category',
                            plural: 'categories',
                            selected: useApiOptions ? categoryId : category,
                            prerequisite: useApiOptions && project == null
                                ? 'Choose project first'
                                : null,
                            localOptions: categories,
                            future: categoryFuture,
                            retry: () => categoryFuture = categoryRequest(),
                            onSelect: (id, name) {
                              category = name;
                              categoryId = id;
                              event = null;
                              eventId = null;
                              eventFuture = eventRequest();
                            },
                          ),
                          SizedBox(height: 10),
                          optionsField(
                            label: 'Event',
                            plural: 'events',
                            selected: _useRemoteRecords ? eventId : event,
                            prerequisite: category == null
                                ? 'Choose category first'
                                : null,
                            localOptions: events,
                            future: eventFuture,
                            retry: () => eventFuture = eventRequest(),
                            onSelect: (id, name) {
                              eventId = id;
                              event = name;
                            },
                          ),
                          SizedBox(height: 10),
                          if (_useRemoteRecords)
                            FutureBuilder<bool>(
                              future: accessFuture,
                              builder: (context, snapshot) {
                                if (snapshot.connectionState !=
                                        ConnectionState.done ||
                                    snapshot.data != true) {
                                  return const SizedBox.shrink();
                                }
                                return SwitchListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: Text('All records'),
                                  subtitle: Text(
                                    'Include records from everyone',
                                  ),
                                  value: showAllRecords,
                                  onChanged: (value) =>
                                      update(() => showAllRecords = value),
                                );
                              },
                            ),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: field(
                                  'Date',
                                  '$date',
                                  {
                                    '0': _useRemoteRecords
                                        ? 'Server default'
                                        : 'Any date',
                                    '1': 'Today',
                                    '2': 'Yesterday',
                                    '3': 'Last 7 days',
                                  },
                                  (v) => update(() => date = int.parse(v)),
                                ),
                              ),
                              SizedBox(width: 8),
                              Expanded(
                                child: field(
                                  'Sort',
                                  oldest ? 'oldest' : 'newest',
                                  {
                                    'newest': 'Newest first',
                                    'oldest': 'Oldest first',
                                  },
                                  (v) => update(() => oldest = v == 'oldest'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.fromLTRB(16, 10, 16, 12),
                    decoration: BoxDecoration(
                      border: Border(top: BorderSide(color: _border)),
                    ),
                    child: Row(
                      children: [
                        OutlinedButton(
                          onPressed: () => update(() {
                            project = null;
                            accessFuture = checkAccess(null);
                            area = null;
                            buildingId = null;
                            areaKey = null;
                            showAreaOptions = false;
                            category = null;
                            categoryId = null;
                            event = null;
                            eventId = null;
                            areaFuture = null;
                            categoryFuture = null;
                            eventFuture = null;
                            date = 0;
                            oldest = false;
                            showAllRecords = false;
                          }),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: _muted,
                            backgroundColor: _surface,
                            minimumSize: Size(64, 46),
                            side: BorderSide(color: _border),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(11),
                            ),
                          ),
                          child: Text('Clear'),
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: FilledButton(
                            onPressed: () => Navigator.pop(context, true),
                            style: FilledButton.styleFrom(
                              backgroundColor: _accent,
                              foregroundColor: context.appColors.buttonText,
                              minimumSize: Size.fromHeight(46),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(11),
                              ),
                            ),
                            child: Text(
                              _useRemoteRecords
                                  ? 'Show Records'
                                  : 'Show $count ${count == 1 ? 'record' : 'records'}',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    if (!mounted || applied != true) return;
    final canViewAllRecords = await accessFuture;
    if (!mounted) return;
    setState(() {
      _selectedProject = project;
      _selectedArea = area;
      _selectedBuildingId = buildingId;
      _selectedAreaKey = areaKey;
      _selectedRoomId = areaKey != null && areaKey!.contains('/rooms:')
          ? _areaIds[areaKey]
          : null;
      _selectedCategory = category;
      _selectedCategoryId = categoryId;
      _selectedEvent = event;
      _selectedEventId = eventId;
      _dateFilter = date;
      _oldestFirst = oldest;
      _showAllRecords = canViewAllRecords && showAllRecords;
    });
    if (_useRemoteRecords) await _load();
  }

  Future<EventDraftRecord?> _editRecord(EventDraftRecord record) async {
    try {
      final item = record.item;
      if (item.type == EventItemType.note) {
        var editedText = item.text;
        final text = await showDialog<String>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            backgroundColor: _surface,
            title: Text(
              'Edit note',
              style: TextStyle(color: context.foregroundColor(Colors.white)),
            ),
            content: TextFormField(
              initialValue: item.text,
              onChanged: (value) => editedText = value,
              autofocus: true,
              minLines: 4,
              maxLines: 10,
              cursorColor: _accent,
              style: TextStyle(color: context.foregroundColor(Colors.white)),
              decoration: InputDecoration(
                enabledBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: _border),
                ),
                focusedBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: _accent),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                style: TextButton.styleFrom(foregroundColor: _accent),
                child: Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, editedText),
                style: FilledButton.styleFrom(
                  backgroundColor: _accent,
                  foregroundColor: context.appColors.buttonText,
                ),
                child: Text('Save'),
              ),
            ],
          ),
        );
        if (text == null) return null;
        if (record.isRemote) {
          if (text == item.text) return null;
          await _updateRemoteRecord(record, note: text);
          return await _reloadEditedRecord(record);
        }
        final scope = record.scope;
        if (scope == null) throw StateError('Draft scope is unavailable');
        final items = await _store.load(scope);
        final index = items.indexWhere((entry) => entry.id == item.id);
        if (index < 0) throw StateError('Note is no longer available');
        items[index] = items[index].withText(text);
        await _store.save(scope, items);
        return EventDraftRecord(
          date: record.date,
          item: items[index],
          file: record.file,
          projectName: record.projectName,
          scope: scope,
        );
      }
      if (item.type == EventItemType.audio) {
        if (mounted)
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Voice recordings cannot be edited.')),
          );
        return null;
      }
      if (record.isRemote) return await _editRemoteFile(record);
      final file = record.file;
      if (file == null || !await file.exists())
        throw StateError('File is unavailable');
      Future<void> saveBytes(List<int> bytes) async {
        if (record.scope != null) {
          await _store.replaceFile(record.scope!, item, bytes);
        } else {
          final temporary = File('${file.path}.tmp');
          await temporary.writeAsBytes(bytes, flush: true);
          await temporary.rename(file.path);
        }
      }

      if (!mounted) return null;
      final bool? saved;
      if (item.type == EventItemType.photo) {
        saved = await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (_) => PhotoEditorPage(file: file, onSave: saveBytes),
          ),
        );
        if (saved == true) await FileImage(file).evict();
      } else {
        final bytes = await file.readAsBytes();
        if (!mounted) return null;
        saved = await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (_) => PdfEditorPage(
              initialBytes: bytes,
              fileName: item.name,
              onSave: saveBytes,
            ),
          ),
        );
      }
      return saved == true ? record : null;
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Unable to edit this update. Please try again.'),
          ),
        );
      return null;
    }
  }

  Future<void> _updateRemoteRecord(EventDraftRecord record, {String note = '', String? filePath}) async {
    final userId = (await sl<SecureStorage>().getUserId()).trim();
    var fileName = record.item.name.trim().split(RegExp(r'[/\\]')).last;
    if (record.item.type == EventItemType.photo) {
      fileName = '${fileName.replaceFirst(RegExp(r'\.[^.]*$'), '')}.png';
    }
    if (fileName.isEmpty || fileName == '.png') {
      fileName = record.item.type == EventItemType.photo ? 'photo.png' : 'document.pdf';
    }
    await RemoteTimeSlotRecordsRepository(sl<Dio>()).updateRecord(
      loginUserId: userId,
      fileNoteId: record.remoteRecordId,
      note: note,
      type: record.item.type == EventItemType.note ? 'Note' : 'File',
      filePath: filePath,
      fileName: fileName,
    );
  }

  Future<EventDraftRecord?> _reloadEditedRecord(EventDraftRecord record) async {
    await _load();
    if (!mounted) return null;
    for (final updated in _records) {
      if (updated.item.id == record.item.id) return updated;
    }
    return null;
  }

  Future<EventDraftRecord?> _editRemoteFile(EventDraftRecord record) async {
    final url = record.remoteUrl;
    if (url == null) throw StateError('File is unavailable');
    final response = await sl<Dio>().get<List<int>>(
      url.toString(),
      options: Options(responseType: ResponseType.bytes),
    );
    final bytes = response.data;
    if (bytes == null || bytes.isEmpty) throw StateError('File is empty');
    final directory = await Directory.systemTemp.createTemp('update_record_edit_');
    try {
      final file = File('${directory.path}/record.${record.item.type == EventItemType.photo ? 'png' : 'pdf'}');
      await file.writeAsBytes(bytes, flush: true);
      if (!mounted) return null;
      Future<void> save(List<int> editedBytes) async {
        await file.writeAsBytes(editedBytes, flush: true);
        await _updateRemoteRecord(record, filePath: file.path);
      }
      final saved = await Navigator.of(context).push<bool>(MaterialPageRoute(
        builder: (_) => record.item.type == EventItemType.photo
            ? PhotoEditorPage(file: file, onSave: save)
            : PdfEditorPage(initialBytes: Uint8List.fromList(bytes), fileName: record.item.name, onSave: save),
      ));
      if (saved != true || !mounted) return null;
      await NetworkImage(url.toString()).evict();
      return await _reloadEditedRecord(record);
    } finally {
      try { await directory.delete(recursive: true); } catch (_) {}
    }
  }

  Future<bool> _confirmDeleteImage(EventDraftRecord record) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          'Delete attachment?',
          style: TextStyle(color: context.foregroundColor(Colors.white)),
        ),
        content: Text(
          'Are you sure you want to delete this attachment? '
          'This action cannot be undone.',
          style: TextStyle(color: context.mutedColor(Colors.white70)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(
              'Cancel',
              style: TextStyle(color: context.mutedColor(Colors.white70)),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(
              'Delete',
              style: TextStyle(
                color: Colors.redAccent,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return false;
    try {
      final scope = record.scope;
      if (scope == null) throw StateError('Draft scope is unavailable');
      final items = await _store.load(scope);
      final index = items.indexWhere((item) => item.id == record.item.id);
      if (index < 0) throw StateError('Update is no longer available');
      final removed = items.removeAt(index);
      await _store.save(scope, items);
      if (removed.fileName != null &&
          !items.any((item) => item.fileName == removed.fileName)) {
        try {
          final file = await _store.file(scope, removed);
          if (await file.exists()) await file.delete();
        } catch (_) {
          // Metadata is already saved; an orphaned file can be cleaned up later.
        }
      }
      if (mounted) {
        setState(
          () => _records.removeWhere(
            (entry) => entry.scope == scope && entry.item.id == record.item.id,
          ),
        );
      }
      return true;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Unable to delete this update. Please try again.'),
          ),
        );
      }
      return false;
    }
  }

  Future<Size?> _photoSize(EventDraftRecord record) async {
    final file = record.file;
    if (record.item.type != EventItemType.photo || file == null) return null;
    try {
      final codec = await ui.instantiateImageCodec(await file.readAsBytes());
      try {
        final frame = await codec.getNextFrame();
        final size = Size(
          frame.image.width.toDouble(),
          frame.image.height.toDouble(),
        );
        frame.image.dispose();
        return size;
      } finally {
        codec.dispose();
      }
    } catch (_) {
      return null;
    }
  }

  void _open(EventDraftRecord record) {
    final details = _recordDetails(record);
    var current = record;
    var previewVersion = 0;
    var photoSize = _photoSize(record);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => StatefulBuilder(
          builder: (context, refresh) {
            final record = current;
            return Scaffold(
              backgroundColor: _background,
              appBar: AppBar(
                backgroundColor: _background,
                foregroundColor: context.foregroundColor(Colors.white),
                elevation: 0,
                title: Text(switch (record.item.type) {
                  EventItemType.photo => 'Photo',
                  EventItemType.note => 'Note',
                  EventItemType.audio => 'Voice note',
                  EventItemType.pdf => 'PDF',
                }),
                actions: [
                  if (record.isRemote && record.remoteRecordId.isNotEmpty &&
                      record.item.type != EventItemType.audio)
                    IconButton(
                      tooltip: 'Edit',
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () async {
                        final updated = await _editRecord(record);
                        if (updated == null || !context.mounted) return;
                        refresh(() {
                          current = updated;
                          previewVersion++;
                        });
                      },
                    ),
                ],
              ),
              body: Column(
                children: [
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) => Stack(
                        fit: StackFit.expand,
                        children: [
                          // EXISTING IMAGE / PDF / NOTE / VOICE PREVIEW
                          record.item.type == EventItemType.note
                              ? SingleChildScrollView(
                                  padding: EdgeInsets.all(12),
                                  child: SelectableText(
                                    record.item.text,
                                    style: TextStyle(
                                      color: context.foregroundColor(
                                        Colors.white,
                                      ),
                                      fontSize: 16,
                                      height: 1.6,
                                    ),
                                  ),
                                )
                              : record.remoteUrl != null
                              ? EventAttachmentPreview.remote(
                                  key: ValueKey('${record.item.id}:$previewVersion'),
                                  url: record.remoteUrl!,
                                  item: record.item,
                                )
                              : record.file == null
                              ? Center(
                                  child: Text(
                                    'This file is no longer available.',
                                    style: TextStyle(color: _muted),
                                  ),
                                )
                              : EventAttachmentPreview(
                                  key: ValueKey(
                                    '${record.item.id}:$previewVersion',
                                  ),
                                  file: record.file!,
                                  item: record.item,
                                  onEditPdf: () {},
                                  fillPreview:
                                      record.item.type == EventItemType.pdf,
                                  alignTop: true,
                                ),

                          if (!record.isRemote)
                            FutureBuilder<Size?>(
                              future: photoSize,
                              builder: (context, snapshot) {
                                final size = snapshot.data;
                                final photoHeight = size == null
                                    ? null
                                    : applyBoxFit(
                                        BoxFit.contain,
                                        size,
                                        constraints.biggest,
                                      ).destination.height;
                                return Positioned(
                                  left: 0,
                                  right: 0,
                                  top: photoHeight == null
                                      ? null
                                      : (photoHeight - 72).clamp(
                                          0.0,
                                          constraints.maxHeight,
                                        ),
                                  bottom: photoHeight == null ? 16 : null,
                                  child: Center(
                                    child: Container(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.black.withValues(
                                          alpha: 0.55,
                                        ),
                                        borderRadius: BorderRadius.circular(30),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          // CROSS ICON - DELETE
                                          IconButton(
                                            tooltip: 'Delete attachment',
                                            icon: Icon(
                                              Icons.close_rounded,
                                              color: Colors.redAccent,
                                              size: 25,
                                            ),
                                            onPressed: () async {
                                              final deleted =
                                                  await _confirmDeleteImage(
                                                    record,
                                                  );
                                              if (deleted && context.mounted)
                                                Navigator.of(context).pop();
                                            },
                                          ),

                                          SizedBox(width: 14),

                                          // EDIT ICON
                                          IconButton(
                                            tooltip: 'Edit attachment',
                                            icon: Icon(
                                              Icons.edit_outlined,
                                              color: context.foregroundColor(
                                                Colors.white,
                                              ),
                                              size: 23,
                                            ),
                                            onPressed: () async {
                                              final updated = await _editRecord(
                                                record,
                                              );
                                              if (updated == null ||
                                                  !context.mounted)
                                                return;
                                              refresh(() {
                                                current = updated;
                                                previewVersion++;
                                                photoSize = _photoSize(updated);
                                              });
                                              if (mounted)
                                                setState(() {
                                                  final index = _records
                                                      .indexOf(record);
                                                  if (index >= 0)
                                                    _records[index] = updated;
                                                });
                                            },
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                        ],
                      ),
                    ),
                  ),

                  Container(
                    width: double.infinity,
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.sizeOf(context).height * 0.35,
                    ),
                    color: _background,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // _verticalDetail('Created by', record.createdBy),
                          _verticalDetail(
                            'Created by',
                            record.companyName.trim().isNotEmpty
                                ? '${record.createdBy} (${record.companyName})'
                                : record.createdBy,
                          ),

                          const SizedBox(height: 6),

                          _verticalDetail(
                            'Project ',
                            _recordProjectName(record),
                          ),

                          const SizedBox(height: 6),

                          _verticalDetail(
                            'Date',
                            DateFormat('d MMM yyyy').format(record.date),
                          ),

                          const SizedBox(height: 6),

                          _verticalDetail(
                            'Area',
                            details['other'] ?? '',
                            //details['area'] ?? '',
                            maxLines: null,
                          ),

                          const SizedBox(height: 6),

                          _verticalDetail(
                            'Category',
                            details['category'] ?? '',
                            maxLines: null,
                          ),

                          const SizedBox(height: 6),

                          _verticalDetail(
                            'Event',
                            details['event'] ?? '',
                            maxLines: null,
                          ),

                          // if (details['other']?.isNotEmpty ?? false) ...[
                          //   const SizedBox(height: 6),

                          //   _verticalDetail(
                          //     'Details',
                          //     details['other'] ?? '',
                          //     maxLines: null,
                          //   ),
                          // ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Map<String, String> _recordDetails(EventDraftRecord record) {
    if (!record.isRemote) {
      return {
        'area': record.item.area.trim(),
        'category': record.item.category.trim(),
        'event': record.item.event.trim(),
        'other': '',
      };
    }

    final details = <String, String>{
      'area': '',
      'category': '',
      'event': '',
      'other': '',
    };

    final unknown = <String>[];

    // Split by newline or comma followed by a known field name.
    final lines = record.areaEventDetails.split(
      RegExp(
        r'\r?\n|,\s*(?=(?:area(?: name)?|category(?: name)?|event(?: name)?)\s*:)',
        caseSensitive: false,
      ),
    );

    for (final rawLine in lines) {
      final line = rawLine.trim();

      if (line.isEmpty) continue;

      final separator = line.indexOf(':');

      if (separator < 0) {
        unknown.add(line);
        continue;
      }

      final key = line.substring(0, separator).trim().toLowerCase();

      final value = line.substring(separator + 1).trim();

      if (key == 'area' || key == 'area name') {
        details['area'] = value;
      } else if (key == 'category' || key == 'category name') {
        details['category'] = value;
      } else if (key == 'event' || key == 'event name') {
        details['event'] = value;
      } else {
        unknown.add(line);
      }
    }

    details['other'] = unknown.join('\n').trim();

    return details;
  }

  Widget _verticalDetail(String label, String value, {int? maxLines = 2}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 95,
          child: Text(
            label,
            style: TextStyle(
              color: _muted,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value.trim().isEmpty ? 'N/A' : value,
            maxLines: maxLines,
            overflow: maxLines == null ? null : TextOverflow.ellipsis,
            style: TextStyle(
              color: context.foregroundColor(Colors.white),
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  // void _open(EventDraftRecord record) {
  //   Navigator.of(context).push(
  //     MaterialPageRoute<void>(
  //       builder: (context) => Scaffold(
  //         backgroundColor: _background,
  //         appBar: AppBar(
  //           backgroundColor: _background,
  //           foregroundColor: context.foregroundColor(Colors.white),
  //           title: Text(switch (record.item.type) {
  //             EventItemType.photo => 'Photo',
  //             EventItemType.note => 'Note',
  //             EventItemType.audio => 'Voice note',
  //             EventItemType.pdf => 'PDF',
  //           }),
  //         ),
  //         body: SafeArea(
  //           child: record.item.type == EventItemType.note
  //               ? SingleChildScrollView(
  //                   padding: EdgeInsets.all(24),
  //                   child: SelectableText(
  //                     record.item.text,
  //                     style: TextStyle(
  //                       color: context.foregroundColor(Colors.white),
  //                       fontSize: 16,
  //                       height: 1.6,
  //                     ),
  //                   ),
  //                 )
  //               : record.file == null
  //               ? Center(
  //                   child: Text(
  //                     'This file is no longer available.',
  //                     style: TextStyle(color: _muted),
  //                   ),
  //                 )
  //               : EventAttachmentPreview(
  //                   file: record.file!,
  //                   item: record.item,
  //                   onEditPdf: () {},
  //                   fillPreview: record.item.type == EventItemType.pdf,
  //                 ),
  //         ),
  //       ),
  //     ),
  //   );
  // }

  @override
  Widget build(BuildContext context) {
    final projects = _projects.entries.toList()
      ..sort((a, b) => a.value.compareTo(b.value));
    final groups = <DateTime, List<EventDraftRecord>>{};
    for (final record in _filtered) {
      groups.putIfAbsent(_day(record.date), () => []).add(record);
    }
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) context.go(AppRouter.dashboard);
      },
      child: Scaffold(
        backgroundColor: _background,
        appBar: CustomAppBar(
          title: 'Records',
          backgroundColor: _background,
          height: 52,
          showBackButton: false,
          actions: _tab == 0
              ? [
                  Tooltip(
                    message: _filterCount == 0
                        ? 'Filters'
                        : 'Filters ($_filterCount active)',
                    child: OutlinedButton(
                      onPressed: _loadingProjects ? null : _showFilters,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(44, 44),
                        padding: EdgeInsets.zero,
                        foregroundColor: _filterCount == 0
                            ? context.foregroundColor(Colors.white)
                            : _accent,
                        backgroundColor: _surface,
                        side: BorderSide(color: _border),
                        shape: const CircleBorder(),
                      ),
                      child: Badge(
                        isLabelVisible: _filterCount > 0,
                        label: Text('$_filterCount'),
                        child: const Icon(Icons.filter_list_rounded, size: 23),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(
                    onPressed: () => setState(() {
                      _selecting = !_selecting;
                      _selectedRecords.clear();
                    }),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      foregroundColor: context.foregroundColor(Colors.white),
                      backgroundColor: _surface,
                      side: BorderSide(color: _border),
                      shape: const StadiumBorder(),
                    ),
                    child: Text(_selecting ? 'Cancel' : 'Select'),
                  ),
                ]
              : null,
        ),
        bottomNavigationBar: _selecting && _tab == 0
            ? SafeArea(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: FilledButton.icon(
                    onPressed: _selectedRecords.isEmpty
                        ? null
                        : _showSharePeople,
                    icon: Icon(Icons.share_outlined),
                    style: FilledButton.styleFrom(
                      backgroundColor: _accent,
                      foregroundColor: context.appColors.buttonText,
                    ),
                    label: Text('${_selectedRecords.length} File selected'),
                  ),
                ),
              )
            : null,
        body: SafeArea(
          child: RefreshIndicator(
            onRefresh: _refresh,
            color: _accent,
            backgroundColor: _surface,
            child: CustomScrollView(
              physics: AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(16, 0, 16, 0),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_tab != 0)
                          Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton.icon(
                              onPressed: () => setState(() {
                                _tab = 0;
                                _peopleSearch = '';
                              }),
                              icon: const Icon(Icons.arrow_back),
                              label: const Text('Records'),
                            ),
                          ),
                        if (_tab == 0) ...[
                          Align(
                            alignment: Alignment.centerLeft,
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                isDense: true,
                                value: _selectedProject ?? '',
                                dropdownColor: _surface,
                                icon: Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  color: _muted,
                                  size: 20,
                                ),
                                style: TextStyle(
                                  color: context.foregroundColor(Colors.white),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                                selectedItemBuilder: (context) =>
                                    [
                                          '',
                                          ...projects.map(
                                            (project) => project.value,
                                          ),
                                        ]
                                        .map(
                                          (name) => Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                Icons.work_outline_rounded,
                                                size: 16,
                                                color: _muted,
                                              ),
                                              SizedBox(width: 8),
                                              ConstrainedBox(
                                                constraints: BoxConstraints(
                                                  maxWidth:
                                                      MediaQuery.sizeOf(
                                                        context,
                                                      ).width -
                                                      100,
                                                ),
                                                child: Text(
                                                  name.isEmpty
                                                      ? 'All projects'
                                                      : name,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    color: context
                                                        .foregroundColor(
                                                          Colors.white,
                                                        ),
                                                  ),
                                                ),
                                              ),
                                              SizedBox(width: 8),
                                            ],
                                          ),
                                        )
                                        .toList(),
                                items: [
                                  DropdownMenuItem(
                                    value: '',
                                    child: Text(
                                      'All projects',
                                      style: TextStyle(
                                        color: context.foregroundColor(
                                          Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                  for (final project in projects)
                                    DropdownMenuItem(
                                      value: project.key,
                                      child: Text(
                                        project.value,
                                        style: TextStyle(
                                          color: context.foregroundColor(
                                            Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                                onChanged: (value) {
                                  setState(
                                    () => _selectProject(
                                      value == '' ? null : value,
                                    ),
                                  );
                                  if (_useRemoteRecords) _load();
                                },
                              ),
                            ),
                          ),
                          SizedBox(height: 12),
                          Container(
                            padding: EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: context.surfaceColor(Color(0xFF092330)),
                              borderRadius: BorderRadius.circular(13),
                              border: Border.all(color: _border),
                            ),
                            child: Row(
                              children: [
                                for (final entry in [
                                  'All',
                                  'Photos',
                                  'Notes/Voice',
                                ].indexed)
                                  Expanded(
                                    flex: 1,
                                    child: Semantics(
                                      selected: _selectedType == entry.$1,
                                      child: TextButton(
                                        onPressed: () => setState(
                                          () => _selectedType = entry.$1,
                                        ),
                                        style: TextButton.styleFrom(
                                          backgroundColor:
                                              _selectedType == entry.$1
                                              ? _accent
                                              : Colors.transparent,
                                          foregroundColor:
                                              _selectedType == entry.$1
                                              ? context.appColors.buttonText
                                              : _muted,
                                          padding: EdgeInsets.symmetric(
                                            vertical: 12,
                                            horizontal: 2,
                                          ),
                                          minimumSize: Size(0, 44),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              9,
                                            ),
                                          ),
                                          textStyle: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        child: Text(entry.$2, maxLines: 1),
                                      ),
                                    ),
                                  ),
                                PopupMenuButton<int>(
                                  tooltip: 'Shared records',
                                  color: _surface,
                                  icon: Icon(Icons.more_horiz, color: _muted),
                                  onSelected: (value) {
                                    _showSharePeople(mode: value);
                                  },
                                  itemBuilder: (_) => [
                                    PopupMenuItem(
                                      value: 1,
                                      child: Text(
                                        'Sent',
                                        style: TextStyle(
                                          color: context.foregroundColor(
                                            Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                    PopupMenuItem(
                                      value: 2,
                                      child: Text(
                                        'Received',
                                        style: TextStyle(
                                          color: context.foregroundColor(
                                            Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          SizedBox(height: 20),
                        ],
                      ],
                    ),
                  ),
                ),
                if (_tab != 0)
                  SliverFillRemaining(child: _sharedPeople())
                else if (_loading)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: CircularProgressIndicator(color: _accent),
                    ),
                  )
                else if (_error != null || groups.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: _emptyState(),
                  )
                else
                  for (final entry in groups.entries) ...[
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(16, 0, 16, 12),
                      sliver: SliverToBoxAdapter(
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                _dayLabel(entry.key),
                                style: TextStyle(
                                  color: context.foregroundColor(Colors.white),
                                  fontSize: 20,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: -0.5,
                                ),
                              ),
                            ),
                            Text(
                              DateFormat(
                                entry.key.year == DateTime.now().year
                                    ? 'd MMM'
                                    : 'd MMM yyyy',
                              ).format(entry.key),
                              style: TextStyle(
                                color: _muted,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(16, 0, 16, 24),
                      sliver: SliverGrid(
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          mainAxisSpacing: 6,
                          crossAxisSpacing: 6,
                        ),
                        delegate: SliverChildBuilderDelegate(
                          (context, index) => _recordCard(entry.value[index]),
                          childCount: entry.value.length,
                        ),
                      ),
                    ),
                  ],
                SliverToBoxAdapter(child: SizedBox(height: 20)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _recordKey(EventDraftRecord record) =>
      jsonEncode([record.scope, record.item.id]);

  String _initials(String name) => name
      .split(' ')
      .where((part) => part.isNotEmpty)
      .map((part) => part[0])
      .take(2)
      .join()
      .toUpperCase();

  Widget _personTile(
    String name,
    String subtitle, {
    VoidCallback? onTap,
    bool selected = false,
    bool choosing = false,
  }) => Card(
    color: _surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: BorderSide(
        color: selected ? _accent : _border,
        width: selected ? 2 : 1,
      ),
    ),
    child: ListTile(
      onTap: onTap,
      leading: CircleAvatar(
        backgroundColor: context.surfaceColor(Color(0xFF285364)),
        child: Text(
          _initials(name),
          style: TextStyle(color: _accent, fontWeight: FontWeight.bold),
        ),
      ),
      title: Text(
        name,
        style: TextStyle(
          color: context.foregroundColor(Colors.white),
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Text(subtitle, style: TextStyle(color: _muted)),
      trailing: Icon(
        choosing
            ? (selected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked)
            : Icons.chevron_right,
        color: selected ? _accent : _muted,
      ),
    ),
  );

  Widget _peopleSearchField(ValueChanged<String> onChanged) => TextField(
    onChanged: onChanged,
    style: TextStyle(color: context.foregroundColor(Colors.white)),
    decoration: InputDecoration(
      prefixIcon: Icon(Icons.search, color: _muted),
      hintText: 'Search people',
      hintStyle: TextStyle(color: _muted),
      filled: true,
      fillColor: _surface,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );

  Future<void> _showSharePeople({int mode = 0}) async {
    String userId;
    try {
      userId = (await sl<SecureStorage>().getUserId()).trim();
      if (userId.isEmpty) throw StateError('Missing user ID');
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to load people. Please sign in again.'),
          ),
        );
      return;
    }
    if (!mounted) return;
    final bloc = sl<SubCompanyBloc>();
    final shareBloc = ShareRecordingBloc(
      shareRecordingUsecases: ShareRecordingUsecases(
        shareRecordRepo: ShareRecordRepoImp(RecordShareDatasource(DioClient())),
      ),
    );
    bloc.add(GetInvitePeopleEvent(loginUserId: userId, type: "user_wise"));
    InvitePeopleEntity? selectedPerson;
    var sharing = false;
    var search = '';
    var showSearch = false;
    try {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: _background,
        builder: (pageContext) => StatefulBuilder(
          builder: (context, update) => BlocBuilder<SubCompanyBloc, SubCompanyState>(
            bloc: bloc,
            builder: (context, state) {
              final allPeople = state is GetInvitePeopleSuccess
                  ? state.response.result
                  : <InvitePeopleEntity>[];
              final people = allPeople
                  .where(
                    (person) =>
                        person.name.toLowerCase().contains(
                          search.toLowerCase(),
                        ) ||
                        person.mobileNo.contains(search),
                  )
                  .toList();
              return SizedBox(
                height: MediaQuery.sizeOf(context).height * .7,
                child: SafeArea(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      8,
                      16,
                      16 + MediaQuery.viewInsetsOf(context).bottom,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                mode == 0
                                    ? 'Share files'
                                    : mode == 1
                                    ? 'Shared with'
                                    : 'Shared by',
                                style: TextStyle(
                                  color: context.foregroundColor(Colors.white),
                                  fontSize: 20,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: showSearch ? 'Hide search' : 'Search',
                              onPressed: () => update(() {
                                showSearch = !showSearch;
                                if (!showSearch) {
                                  search = '';
                                  FocusScope.of(context).unfocus();
                                }
                              }),
                              icon: const Icon(Icons.search),
                            ),
                            IconButton(
                              tooltip: 'Close',
                              onPressed: sharing
                                  ? null
                                  : () => Navigator.pop(pageContext),
                              icon: const Icon(Icons.close),
                            ),
                          ],
                        ),
                        if (mode == 0)
                          Text(
                            '${_selectedRecords.length} files selected Choose a person',
                            style: TextStyle(
                              color: context.foregroundColor(Colors.white),
                            ),
                          ),
                        if (showSearch) ...[
                          const SizedBox(height: 12),
                          _peopleSearchField(
                            (value) => update(() => search = value),
                          ),
                        ],
                        SizedBox(height: 16),
                        Expanded(
                          child:
                              state is SubCompanyLoading ||
                                  state is SubCompanyInitial
                              ? const Center(child: CircularProgressIndicator())
                              : state is SubCompanyError
                              ? Center(
                                  child: TextButton(
                                    onPressed: () => bloc.add(
                                      GetInvitePeopleEvent(
                                        loginUserId: userId,
                                        type: 'user-wise',
                                      ),
                                    ),
                                    child: const Text(
                                      'Unable to load people. Tap to retry.',
                                    ),
                                  ),
                                )
                              : people.isEmpty
                              ? Center(
                                  child: Text(
                                    'No matching people',
                                    style: TextStyle(color: _muted),
                                  ),
                                )
                              : ListView(
                                  children: [
                                    for (final person in people)
                                      _personTile(
                                        person.name,
                                        person.mobileNo,
                                        choosing: mode == 0,
                                        selected:
                                            selectedPerson?.userId ==
                                            person.userId,
                                        onTap: () {
                                          if (mode == 0) {
                                            update(
                                              () => selectedPerson = person,
                                            );
                                          } else {
                                            Navigator.pop(pageContext);
                                            _openSharedPerson(
                                              person,
                                              mode == 2,
                                              userId,
                                            );
                                          }
                                        },
                                      ),
                                  ],
                                ),
                        ),
                        if (mode == 0)
                          FilledButton.icon(
                            onPressed: selectedPerson == null || sharing
                                ? null
                                : () async {
                                    final files = <Map<String, dynamic>>[];
                                    for (final record in _selectedRecords) {
                                      final parts = record.item.id.split(':');
                                      final id = parts.length == 4
                                          ? int.tryParse(parts.last)
                                          : null;
                                      final expectedKind =
                                          record.item.type == EventItemType.note
                                          ? 'note'
                                          : 'file';
                                      if (!record.isRemote ||
                                          id == null ||
                                          id <= 0 ||
                                          parts[2] != expectedKind) {
                                        ScaffoldMessenger.of(
                                          pageContext,
                                        ).showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Only saved server records can be shared.',
                                            ),
                                          ),
                                        );
                                        return;
                                      }
                                      files.add({
                                        'file_type': switch (record.item.type) {
                                          EventItemType.photo => 'IMAGE',
                                          EventItemType.note => 'NOTE',
                                          EventItemType.pdf => 'PDF',
                                          EventItemType.audio => 'AUDIO',
                                        },
                                        'file_id': id,
                                      });
                                    }
                                    update(() => sharing = true);
                                    try {
                                      final currentUser =
                                          (await sl<SecureStorage>()
                                                  .getUserId())
                                              .trim();
                                      if (currentUser != userId)
                                        throw StateError(
                                          'Your sign-in changed. Please reopen sharing.',
                                        );
                                      final result = shareBloc.stream
                                          .firstWhere(
                                            (state) =>
                                                state.status ==
                                                    ShareRecordingStatus
                                                        .success ||
                                                state.status ==
                                                    ShareRecordingStatus
                                                        .failure,
                                          );
                                      shareBloc.add(
                                        ShareRecordingDataEvent(
                                          jsonData: {
                                            'login_user_id': userId,
                                            'share_to_user_id':
                                                selectedPerson!.userId,
                                            'files_arr': jsonEncode(files),
                                          },
                                        ),
                                      );
                                      final state = await result;
                                      if (state.status ==
                                          ShareRecordingStatus.failure)
                                        throw Exception(state.errorMessage);
                                      if (!mounted || !pageContext.mounted)
                                        return;
                                      setState(() {
                                        _selectedRecords.clear();
                                        _selecting = false;
                                        _tab = 0;
                                        _peopleSearch = '';
                                      });
                                      Navigator.pop(pageContext);
                                    } catch (error) {
                                      if (pageContext.mounted)
                                        ScaffoldMessenger.of(
                                          pageContext,
                                        ).showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              'Could not share records: ${error.toString().replaceFirst('Exception: ', '')}',
                                            ),
                                          ),
                                        );
                                    } finally {
                                      if (pageContext.mounted)
                                        update(() => sharing = false);
                                    }
                                  },
                            icon: Icon(Icons.send_outlined),
                            label: Text(
                              sharing
                                  ? 'Sharing...'
                                  : 'Share ${_selectedRecords.length} Files',
                            ),
                            style: FilledButton.styleFrom(
                              backgroundColor: _accent,
                              foregroundColor: context.appColors.buttonText,
                              minimumSize: Size.fromHeight(50),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      );
    } finally {
      await bloc.close();
      await shareBloc.close();
    }
  }

  Future<void> _openSharedPerson(
    InvitePeopleEntity person,
    bool received,
    String userId,
  ) async {
    final bloc = ShareRecordingBloc(
      shareRecordingUsecases: ShareRecordingUsecases(
        shareRecordRepo: ShareRecordRepoImp(RecordShareDatasource(DioClient())),
      ),
    );
    void load() => bloc.add(
      SendReceivedRecordsEvent(
        userId: userId,
        sentUserId: person.userId,
        type: received ? 'Received' : 'Send',
      ),
    );
    load();
    var filter = 0;
    bool matches(String type, int selected) {
      final value = type.trim().toUpperCase();
      if (selected == 0) return true;
      if (selected == 1) return value == 'IMAGE' || value == 'PHOTO';
      return value == 'NOTE' ||
          value == 'AUDIO' ||
          value == 'VOICE' ||
          value == 'RECORDING' ||
          value == 'PDF';
    }

    try {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (pageContext) => StatefulBuilder(
            builder: (context, update) => Scaffold(
              backgroundColor: pageContext.backgroundColor(
                const Color(0xFF0C2938),
              ),
              appBar: AppBar(title: Text(person.name)),
              body: BlocBuilder<ShareRecordingBloc, ShareRecordingState>(
                bloc: bloc,
                builder: (context, state) {
                  if (state.status == ShareRecordingStatus.initial ||
                      state.status == ShareRecordingStatus.loading) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (state.status == ShareRecordingStatus.failure) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(state.errorMessage ?? 'Unable to load records.'),
                          TextButton(
                            onPressed: load,
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    );
                  }
                  final records = <EventDraftRecord>[];
                  for (final shared
                      in state.sharedFilesResponseEntity?.result ?? []) {
                    final date =
                        DateTime.tryParse(shared.date) ?? DateTime.now();
                    for (final note in shared.notesArray) {
                      final text = note is Map
                          ? (note['fld_note'] ?? note['note'] ?? '').toString()
                          : note.toString();
                      if (filter != 1) {
                        records.add(
                          EventDraftRecord(
                            date: date,
                            projectId: '',
                            item: EventDraftItem(
                              id: '${date.microsecondsSinceEpoch}',
                              type: EventItemType.note,
                              name: 'Note',
                              text: text,
                            ),
                          ),
                        );
                      }
                    }
                    for (final file in shared.filesArray) {
                      final type = file.type.isEmpty
                          ? shared.fileType
                          : file.type;
                      if (!matches(type, filter)) continue;
                      final itemType = switch (type.toUpperCase()) {
                        'IMAGE' || 'PHOTO' => EventItemType.photo,
                        'AUDIO' ||
                        'VOICE' ||
                        'RECORDING' => EventItemType.audio,
                        'PDF' => EventItemType.pdf,
                        _ => null,
                      };
                      if (itemType == null) continue;
                      final path = file.fileName.trim();
                      final uri = path.isEmpty
                          ? null
                          : Uri.parse(ApiClient.imageRecord).resolve(path);
                      records.add(
                        EventDraftRecord(
                          date: date,
                          projectId: '',
                          remoteUrl: uri,
                          item: EventDraftItem(
                            id: '${date.microsecondsSinceEpoch}',
                            type: itemType,
                            name: path,
                          ),
                        ),
                      );
                    }
                  }
                  final groups = <DateTime, List<EventDraftRecord>>{};
                  for (final record in records) {
                    final day = DateTime(
                      record.date.year,
                      record.date.month,
                      record.date.day,
                    );
                    groups.putIfAbsent(day, () => []).add(record);
                  }
                  final days = groups.keys.toList()
                    ..sort((a, b) => b.compareTo(a));
                  return Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                        child: Row(
                          children: [
                            for (final entry in [
                              'All',
                              'Photos',
                              'Notes/Voice',
                            ].indexed)
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 2,
                                  ),
                                  child: TextButton(
                                    onPressed: () =>
                                        update(() => filter = entry.$1),
                                    style: TextButton.styleFrom(
                                      backgroundColor: filter == entry.$1
                                          ? _accent
                                          : _surface,
                                      foregroundColor: filter == entry.$1
                                          ? context.appColors.buttonText
                                          : context.foregroundColor(
                                              Colors.white,
                                            ),
                                    ),
                                    child: Text(entry.$2),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: records.isEmpty
                            ? const Center(
                                child: Text('No matching shared records.'),
                              )
                            : CustomScrollView(
                                slivers: [
                                  for (final day in days) ...[
                                    SliverPadding(
                                      padding: const EdgeInsets.fromLTRB(
                                        16,
                                        16,
                                        16,
                                        12,
                                      ),
                                      sliver: SliverToBoxAdapter(
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                _dayLabel(day),
                                                style: TextStyle(
                                                  color: context
                                                      .foregroundColor(
                                                        Colors.white,
                                                      ),
                                                  fontSize: 20,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                            Text(
                                              DateFormat(
                                                day.year == DateTime.now().year
                                                    ? 'd MMM'
                                                    : 'd MMM yyyy',
                                              ).format(day),
                                              style: TextStyle(
                                                color: _muted,
                                                fontSize: 12,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    SliverPadding(
                                      padding: const EdgeInsets.fromLTRB(
                                        16,
                                        0,
                                        16,
                                        24,
                                      ),
                                      sliver: SliverGrid(
                                        gridDelegate:
                                            const SliverGridDelegateWithFixedCrossAxisCount(
                                              crossAxisCount: 3,
                                              mainAxisSpacing: 6,
                                              crossAxisSpacing: 6,
                                            ),
                                        delegate: SliverChildBuilderDelegate(
                                          (context, index) => _recordCard(
                                            groups[day]![index],
                                            readOnly: true,
                                          ),
                                          childCount: groups[day]!.length,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      );
    } finally {
      await bloc.close();
    }
  }

  Widget _sharedPeople() {
    final received = _tab == 2;
    return Padding(
      padding: EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            received ? 'Shared by' : 'Shared with',
            style: TextStyle(
              color: context.foregroundColor(Colors.white),
              fontSize: 20,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 16),
          _peopleSearchField((value) => setState(() => _peopleSearch = value)),
          SizedBox(height: 12),
          Expanded(
            child: _sharedPeopleBloc == null
                ? const Center(child: CircularProgressIndicator())
                : BlocBuilder<SubCompanyBloc, SubCompanyState>(
                    bloc: _sharedPeopleBloc,
                    builder: (context, state) {
                      if (state is SubCompanyInitial ||
                          state is SubCompanyLoading)
                        return const Center(child: CircularProgressIndicator());
                      if (state is SubCompanyError)
                        return Center(
                          child: TextButton(
                            onPressed: _loadSharedPeople,
                            child: const Text(
                              'Unable to load people. Tap to retry.',
                            ),
                          ),
                        );
                      final people = state is GetInvitePeopleSuccess
                          ? state.response.result
                                .where(
                                  (person) =>
                                      person.name.toLowerCase().contains(
                                        _peopleSearch.toLowerCase(),
                                      ) ||
                                      person.mobileNo.contains(_peopleSearch),
                                )
                                .toList()
                          : <InvitePeopleEntity>[];
                      return people.isEmpty
                          ? Center(
                              child: Text(
                                _peopleSearch.isNotEmpty
                                    ? 'No matching people'
                                    : 'No invited people found',
                                style: TextStyle(color: _muted),
                              ),
                            )
                          : ListView(
                              children: [
                                for (final person in people)
                                  _personTile(
                                    person.name,
                                    person.mobileNo,
                                    onTap: () async {
                                      final userId =
                                          (await sl<SecureStorage>()
                                                  .getUserId())
                                              .trim();
                                      if (mounted && userId.isNotEmpty)
                                        _openSharedPerson(
                                          person,
                                          received,
                                          userId,
                                        );
                                    },
                                  ),
                              ],
                            );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _emptyState() => Padding(
    padding: EdgeInsets.all(24),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          _error != null ? Icons.cloud_off_outlined : Icons.folder_open_rounded,
          size: 44,
          color: _muted,
        ),
        SizedBox(height: 16),
        Text(
          _error != null
              ? 'Records unavailable'
              : _records.isEmpty
              ? 'Your records start here'
              : 'No matching records',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: context.foregroundColor(Colors.white),
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        SizedBox(height: 8),
        Text(
          _error ??
              (_records.isEmpty
                  ? 'Capture a photo, note or voice recording during a work session.'
                  : 'Try another project, record type or date filter.'),
          textAlign: TextAlign.center,
          style: TextStyle(color: _muted, fontSize: 13, height: 1.5),
        ),
        if (_error != null)
          TextButton(onPressed: _load, child: Text('Try again')),
        if (_error == null && (_records.isNotEmpty || _filterCount > 0))
          TextButton(
            onPressed: () {
              setState(() {
                _selectedType = 0;
                _dateFilter = 0;
                _oldestFirst = false;
                _showAllRecords = false;
                _selectProject(null);
              });
              if (_useRemoteRecords) _load();
            },
            child: Text('Clear filters'),
          ),
      ],
    ),
  );

  Widget _recordCard(EventDraftRecord record, {bool readOnly = false}) {
    final selected = _selectedRecords.contains(record);
    final photo = record.item.type == EventItemType.photo;
    final voice = record.item.type == EventItemType.audio;
    final time = record.isRemote ? record.date : record.createdAt;
    final label = time == null ? '' : DateFormat('HH:mm').format(time);
    return Semantics(
      button: true,
      label: '${record.item.type.name} ${_recordProjectName(record)} $label',
      child: Material(
        color: voice ? context.surfaceColor(Color(0xFF133D44)) : _surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(
            color: selected ? _accent : _border,
            width: selected ? 2 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            Positioned.fill(
              child: InkWell(
                onTap: () {
                  if (readOnly || !_selecting) {
                    _open(record);
                    return;
                  }
                  setState(() {
                    if (selected) {
                      _selectedRecords.remove(record);
                    } else {
                      _selectedRecords.add(record);
                    }
                  });
                },
                child: photo
                    ? Stack(
                        fit: StackFit.expand,
                        children: [
                          if (record.file != null)
                            Image.file(
                              record.file!,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Icon(
                                Icons.broken_image_outlined,
                                color: _muted,
                              ),
                            )
                          else if (record.remoteUrl case final url?)
                            Image.network(
                              url.toString(),
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Icon(
                                Icons.broken_image_outlined,
                                color: _muted,
                              ),
                            )
                          else
                            Icon(
                              Icons.image_not_supported_outlined,
                              color: _muted,
                            ),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.center,
                                end: Alignment.bottomCenter,
                                colors: [Colors.transparent, Colors.black54],
                              ),
                            ),
                          ),
                        ],
                      )
                    : Padding(
                        padding: EdgeInsets.fromLTRB(9, 9, 9, 25),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  voice
                                      ? Icons.mic_none_rounded
                                      : record.item.type == EventItemType.pdf
                                      ? Icons.picture_as_pdf_outlined
                                      : Icons.description_outlined,
                                  color: voice
                                      ? context.mutedColor(Color(0xFF9ED4D1))
                                      : _muted,
                                  size: 13,
                                ),
                                SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    voice
                                        ? 'Voice'
                                        : record.item.type == EventItemType.pdf
                                        ? 'PDF'
                                        : 'Note',
                                    maxLines: 1,
                                    style: TextStyle(
                                      color: _muted,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 8),
                            Expanded(
                              child: voice
                                  ? Center(
                                      child: Icon(
                                        Icons.graphic_eq_rounded,
                                        size: 40,
                                        color: context.mutedColor(
                                          Color(0xFF91CECA),
                                        ),
                                      ),
                                    )
                                  : LayoutBuilder(
                                      builder: (context, constraints) => Text(
                                        record.item.type == EventItemType.note
                                            ? record.item.text
                                            : 'Tap to open',
                                        maxLines: (constraints.maxHeight / 17)
                                            .floor()
                                            .clamp(1, 4),
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: context.foregroundColor(
                                            Colors.white,
                                          ),
                                          fontSize: 12,
                                          height: 1.35,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                            ),
                          ],
                        ),
                      ),
              ),
            ),
            if (label.isNotEmpty)
              Positioned(
                left: 6,
                bottom: 6,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            if (!readOnly &&
                !_selecting &&
                ((record.isRemote && record.remoteRecordId.isNotEmpty) ||
                    (!record.isRemote && record.scope != null)) &&
                !voice)
              Positioned(
                right: 6,
                bottom: 6,
                child: Material(
                  color: Colors.black54,
                  shape: const CircleBorder(),
                  child: IconButton(
                    tooltip: 'Edit',
                    icon: const Icon(Icons.edit, color: Colors.white, size: 12),
                    constraints: const BoxConstraints(
                      minWidth: 20,
                      minHeight: 20,
                    ),
                    padding: EdgeInsets.zero,
                    visualDensity: VisualDensity.compact,
                    onPressed: () async {
                      final updated = await _editRecord(record);
                      if (updated == null || !mounted) return;
                      setState(() {
                        final index = _records.indexOf(record);
                        if (index >= 0) _records[index] = updated;
                      });
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
