import '../domain/entities/submit_event_data_entity.dart';
import 'package:dropline/core/theme/appcolors.dart';
import 'package:dropline/core/router/bottom_navigation.dart';
import 'package:dropline/core/router/app_router.dart';
import 'package:go_router/go_router.dart';
import 'package:dropline/core/theme/app_theme.dart';
import 'package:dropline/core/utility/widgets/appbar.dart';
import 'package:dropline/features/projectevent/presentation/bloc/project_event_bloc.dart';
import 'package:dropline/features/projectevent/presentation/bloc/project_event_event.dart';
import 'package:dropline/features/projectevent/presentation/bloc/project_event_state.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:dropline/core/di/global_di.dart';
import 'package:dropline/features/event/domain/usecases/load_event_options.dart';

class ProjectEventPage extends StatefulWidget {
  const ProjectEventPage({
    super.key,
    required this.loginUserId,
    this.projectId = '',
    this.companyId = '',
    this.projectName = 'Laxmi Gauri',
    this.companyName = 'Apex Build',
  });
  final String loginUserId;
  final String projectId, companyId, projectName, companyName;
  @override
  State<ProjectEventPage> createState() => _ProjectEventPageState();
}

class _EventCategory {
  _EventCategory(this.name, this.events, {this.id = ''});
  final String id;
  String name;
  List<String> events;
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'events': events};
  factory _EventCategory.fromJson(dynamic value) => _EventCategory(
    value['name'] as String,
    List<String>.from(value['events'] as List),
    id: value['id']?.toString() ?? '',
  );
}

class _ProjectEventPageState extends State<ProjectEventPage> {
  Color get bg => context.backgroundColor(const Color(0xFF092A3B));
  Color get surface => context.surfaceColor(const Color(0xFF123449));
  Color get border => context.borderColor(const Color(0xFF31576B));
  Color get muted => context.mutedColor(const Color(0xFF9FC1D7));
  Color get white => context.foregroundColor(const Color(0xFFF0F4FC));
  static const primaryAccent = AppColors.primary;
  final categories = <_EventCategory>[];
  final addText = TextEditingController(),
      editText = TextEditingController(),
      categoryText = TextEditingController();
  final _eventFocus = FocusNode();
  final _editFocus = FocusNode();
  final _categoryFocus = FocusNode();
  int selected = 0;
  int? editing;
  bool newCategory = false, loading = true, closing = false, loadFailed = false;
  bool isCategorySubmitting = false;
  bool _loadingExistingEvents = false;
  String? _existingEventsError;
  List<String> _existingEvents = [];
  final Map<String, Set<String>> _serverEventNames = {};
  final Map<String, Map<String, String>> _serverEventDefaults = {};
  final Map<String, Map<String, String>> _serverEventIds = {};
  _EventCategory? _mutatingCategory;
  String? _mutatingEventName;
  String? _updatedEventName;
  final Set<String> _newCategoryNames = {};
  int _eventsRequest = 0;
  String? _selectAfterRefresh;
  List<_EventCategory> _cachedCategories = [];
  Future<void> pendingSave = Future.value();
  WorkspaceExitScope? _workspaceScope;
  late final Future<bool> Function(int) _workspaceHandler = _requestWorkspace;
  int _exitDestination = 1;
  bool _exitToPrevious = false;
  bool _allowPop = false;
  String? _originalDraft;
  String? _initialSnapshot;
  bool _categoryAdded = false;
  bool _exitAfterCategory = false;
  bool _exitAfterSubmission = false;
  bool _promptingExit = false;
  bool _initialFocusDone = false;
  String get keyName =>
      'project_event_pending_v2:${jsonEncode([widget.loginUserId, widget.companyId.isEmpty ? widget.companyName : widget.companyId, widget.projectId.isEmpty ? widget.projectName : widget.projectId])}';
  _EventCategory? get current =>
      categories.isEmpty ? null : categories[selected];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) load();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = WorkspaceExitScope.maybeOf(context);
    if (_workspaceScope?.controller != scope?.controller) {
      _workspaceScope?.controller.unregister(_workspaceHandler);
      _workspaceScope = scope;
      scope?.controller.register(_workspaceHandler);
    }
  }

  @override
  void dispose() {
    _workspaceScope?.controller.unregister(_workspaceHandler);
    _eventFocus.dispose();
    _editFocus.dispose();
    _categoryFocus.dispose();
    addText.dispose();
    editText.dispose();
    categoryText.dispose();
    super.dispose();
  }

  void _focusEmptyList() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || loading || closing || newCategory || _loadingExistingEvents) return;
      if (current == null) {
        _categoryFocus.requestFocus();
      } else if (current!.events.isEmpty) {
        _eventFocus.requestFocus();
      }
    });
  }

  void _focusInitialInput() {
    if (_initialFocusDone || loading || closing || _loadingExistingEvents ||
        loadFailed || _existingEventsError != null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _initialFocusDone || loading || closing ||
          _loadingExistingEvents || ModalRoute.of(context)?.isCurrent != true) return;
      _initialFocusDone = true;
      (current == null ? _categoryFocus : _eventFocus).requestFocus();
      SystemChannels.textInput.invokeMethod<void>('TextInput.show');
    });
  }

  Future<void> _loadExistingEvents() async {
    final category = current;
    final request = ++_eventsRequest;
    if (category == null || category.id.isEmpty) {
      setState(() { _existingEvents = []; _loadingExistingEvents = false; _existingEventsError = null; });
      _focusInitialInput();
      return;
    }
    if (_newCategoryNames.remove(category.name.trim().toLowerCase())) {
      setState(() { _existingEvents = []; _serverEventNames[category.id] = {}; _loadingExistingEvents = false; _existingEventsError = null; });
      _focusInitialInput();
      return;
    }
    setState(() { _existingEvents = []; _loadingExistingEvents = true; _existingEventsError = null; });
    try {
      final events = await sl<LoadEventOptions>().events(widget.loginUserId, widget.projectId, category.id);
      if (!mounted || request != _eventsRequest) return;
      setState(() {
        _existingEvents = events.map((event) => event.name).toList();
        _serverEventDefaults[category.id] = {
          for (final event in events)
            event.name.trim().toLowerCase(): event.catDefault,
        };
        _serverEventIds[category.id] = {
          for (final event in events)
            event.name.trim().toLowerCase(): event.id,
        };
        final names = _existingEvents.map((name) => name.trim().toLowerCase()).toSet();
        _serverEventNames[category.id] = names;
        category.events = [
          ..._existingEvents,
          ...category.events.where((name) => !names.contains(name.trim().toLowerCase())),
        ];
        _loadingExistingEvents = false;
      });
      _focusInitialInput();
    } catch (_) {
      if (!mounted || request != _eventsRequest) return;
      setState(() { _loadingExistingEvents = false; _existingEventsError = 'Unable to load events.'; });
    }
  }

  void error(String message) {
    if (mounted)
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> load() async {
    if (!mounted) return;
    setState(() {
      loading = true;
      loadFailed = false;
    });
    if (widget.loginUserId.trim().isEmpty || widget.projectId.trim().isEmpty) {
      setState(() {
        loading = false;
        loadFailed = true;
      });
      error('Login user ID or project ID not available');
      return;
    }
    try {
      await pendingSave;
    } catch (_) {
      // In-memory events are retained below if a local write failed.
    }
    try {
      final raw = (await SharedPreferences.getInstance()).getString(keyName);
      if (_initialSnapshot == null) _originalDraft = raw;
      final stored = raw == null
          ? <_EventCategory>[]
          : (jsonDecode(raw) as List).map(_EventCategory.fromJson).toList();
      _cachedCategories = [
        ...categories,
        ...stored.where(
          (old) => !categories.any(
            (c) => old.id.isNotEmpty
                ? c.id == old.id
                : c.name.trim().toLowerCase() == old.name.trim().toLowerCase(),
          ),
        ),
      ];
    } catch (_) {
      _cachedCategories = List<_EventCategory>.of(categories);
      error('Unable to read locally saved events.');
    }
    if (!mounted) return;
    context.read<ProjectEventBloc>().add(
      GetEventCategoryEvent(
        loginUserId: widget.loginUserId,
        projectId: widget.projectId,
      ),
    );
  }

  String _localSnapshot() {
    final inactive = _cachedCategories.where(
      (old) => !categories.any(
        (c) => old.id.isNotEmpty
            ? c.id == old.id
            : c.name.trim().toLowerCase() == old.name.trim().toLowerCase(),
      ),
    );
    return jsonEncode(
      [...categories, ...inactive].map((c) => {
        'id': c.id,
        'name': c.name,
        'events': c.events.where((name) => !(_serverEventNames[c.id]?.contains(name.trim().toLowerCase()) ?? false)).toList(),
      }).toList(),
    );
  }

  Future<void> save() {
    final snapshot = _localSnapshot();
    final write = pendingSave.catchError((Object _) {}).then((_) async {
      final ok = await (await SharedPreferences.getInstance()).setString(
        keyName,
        snapshot,
      );
      if (!ok) throw StateError('Local save failed');
    });
    pendingSave = write;
    write.catchError((Object _) {
      error('Could not save locally. Tap Done to retry.');
    });
    return write;
  }

  List<String> parsed(String s) => s
      .split(RegExp(r'[,\r\n]+'))
      .map((e) => e.trim())
      .where((e) => e.isNotEmpty)
      .toList();
  bool addEvents({bool optional = false, bool refocus = true}) {
    if (newCategory || closing) return false;
    if (current == null) {
      error('Create a category first');
      return false;
    }
    final names = parsed(addText.text);
    if (names.isEmpty) {
      if (!optional) error('Enter an event');
      return optional;
    }
    final known = current!.events.map((e) => e.toLowerCase()).toSet();
    final added = names.where((e) => known.add(e.toLowerCase())).toList();
    if (added.isEmpty) {
      error('Events already exist');
      return false;
    }
    setState(() {
      current!.events.addAll(added);
      addText.clear();
    });
    if (refocus) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !closing && !newCategory) {
          _eventFocus.requestFocus();
          SystemChannels.textInput.invokeMethod<void>('TextInput.show');
        }
      });
    }
    save();
    return true;
  }

  void selectCategory(int index) {
    if (closing || isCategorySubmitting) return;
    if (index == selected || !saveEdit()) return;
    setState(() {
      selected = index;
      addText.clear();
    });
    _loadExistingEvents();
    _focusEmptyList();
  }

  void createCategory() {
    if (isCategorySubmitting || loading || closing) return;

    final name = categoryText.text.trim();
    if (name.isEmpty) {
      error('Enter category name');
      return;
    }
    if (widget.loginUserId.trim().isEmpty) {
      error('Login user ID not available');
      return;
    }
    if (widget.projectId.trim().isEmpty) {
      error('Project ID not available');
      return;
    }
    if (categories.any((c) => c.name.toLowerCase() == name.toLowerCase())) {
      error('Category already exists');
      return;
    }
    if (!saveEdit()) return;

    final bloc = context.read<ProjectEventBloc>();
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => isCategorySubmitting = true);

    bloc.add(
      SubmitEventCategoryEvent(
        loginUserId: widget.loginUserId,
        projectId: widget.projectId,
        eventCategoryName: name,
      ),
    );
  }

  void projectEventListener(BuildContext context, ProjectEventState state) {
    if (!mounted) return;

    if (state is UpdateProjectEventSuccess || state is DeleteProjectEventSuccess) {
      final category = _mutatingCategory;
      final oldName = _mutatingEventName;
      if (category != null && oldName != null) {
        final oldKey = oldName.trim().toLowerCase();
        final index = category.events.indexOf(oldName);
        final ids = _serverEventIds[category.id];
        final defaults = _serverEventDefaults[category.id];
        final id = ids?.remove(oldKey);
        final flag = defaults?.remove(oldKey);
        _serverEventNames[category.id]?.remove(oldKey);
        if (state is UpdateProjectEventSuccess && _updatedEventName != null) {
          final name = _updatedEventName!;
          final key = name.toLowerCase();
          if (index >= 0) category.events[index] = name;
          if (id != null) ids![key] = id;
          if (flag != null) defaults![key] = flag;
          _serverEventNames.putIfAbsent(category.id, () => {}).add(key);
        } else if (index >= 0) {
          category.events.removeAt(index);
        }
      }
      setState(() {
        closing = false;
        editing = null;
        editText.clear();
        _mutatingCategory = null;
        _mutatingEventName = null;
        _updatedEventName = null;
      });
      save();
      _focusEmptyList();
    } else if (state is UpdateProjectEventError || state is DeleteProjectEventError) {
      setState(() {
        closing = false;
        _mutatingCategory = null;
        _mutatingEventName = null;
        _updatedEventName = null;
      });
      error(state is UpdateProjectEventError ? state.message : (state as DeleteProjectEventError).message);
    } else if (state is SubmitEventDataLoading) {
      setState(() => closing = true);
    } else if (state is SubmitEventDataSuccess) {
      _finishSubmission();
    } else if (state is SubmitEventDataError) {
      setState(() => closing = false);
      error(state.message);
    } else if (state is GetEventCategoryLoading) {
      setState(() {
        loading = true;
        loadFailed = false;
      });
    } else if (state is GetEventCategorySuccess) {
      final previousId = current?.id;
      final desiredName = _selectAfterRefresh;
      final byId = {
        for (final c in _cachedCategories)
          if (c.id.isNotEmpty) c.id: c.events,
      };
      final legacyByName = {
        for (final c in _cachedCategories)
          if (c.id.isEmpty) c.name.trim().toLowerCase(): c.events,
      };
      final updated = state.response.result
          .map(
            (item) => _EventCategory(
              item.eventCategoryName,
              List<String>.of(
                byId[item.eventCategoryId] ??
                    legacyByName[item.eventCategoryName.trim().toLowerCase()] ??
                    const <String>[],
              ),
              id: item.eventCategoryId,
            ),
          )
          .toList();
      final index = updated.indexWhere(
        (c) => desiredName != null
            ? c.name.trim().toLowerCase() == desiredName.trim().toLowerCase()
            : c.id == previousId,
      );
      setState(() {
        categories.clear();
        categories.addAll(updated);
        selected = index < 0 ? 0 : index;
        loading = false;
        loadFailed = false;
        _selectAfterRefresh = null;
      });
      _initialSnapshot ??= _localSnapshot();
      _loadExistingEvents();
      _focusEmptyList();
      save();
      if (_exitAfterCategory) {
        _exitAfterCategory = false;
        final hasPendingEvents = categories.any((c) => c.events.any((name) =>
            !(_serverEventNames[c.id]?.contains(name.trim().toLowerCase()) ?? false)));
        if (hasPendingEvents) {
          _exitAfterSubmission = true;
          done();
        } else {
          _returnToWorkspace();
        }
      }
    } else if (state is GetEventCategoryError) {
      setState(() {
        loading = false;
        loadFailed = true;
      });
      _focusEmptyList();
      error(state.message);
    } else if (state is SubmitEventCategoryLoading) {
      setState(() => isCategorySubmitting = true);
    } else if (state is SubmitEventCategorySuccess) {
      _categoryAdded = true;
      _newCategoryNames.add(state.categoryName.trim().toLowerCase());
      setState(() {
        _selectAfterRefresh = state.categoryName;
        newCategory = false;
        isCategorySubmitting = false;
        loading = true;
        categoryText.clear();
        editing = null;
        editText.clear();
        addText.clear();
      });
      FocusManager.instance.primaryFocus?.unfocus();
      load();
    } else if (state is SubmitEventCategoryError) {
      _exitAfterCategory = false;
      setState(() => isCategorySubmitting = false);
      error(state.message);
    }
  }

  bool _canModifyEvent(_EventCategory category, String event) {
    final flag = _serverEventDefaults[category.id]?[event.trim().toLowerCase()];
    return flag == null || flag == '0';
  }

  void startEdit(int index) {
    if (closing || isCategorySubmitting) return;
    if (current == null || !_canModifyEvent(current!, current!.events[index])) return;
    if (editing == index || !saveEdit()) return;
    setState(() {
      editing = index;
      editText.text = current!.events[index];
      editText.selection = TextSelection(baseOffset: 0, extentOffset: editText.text.length);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && editing == index) {
        _editFocus.requestFocus();
        SystemChannels.textInput.invokeMethod<void>('TextInput.show');
      }
    });
  }

  Future<void> _showEventActions(_EventCategory category, String event) async {
    if (closing || isCategorySubmitting || !_canModifyEvent(category, event)) return;
    FocusScope.of(context).unfocus();
    final route = ModalBottomSheetRoute<String>(
      isScrollControlled: false,
      backgroundColor: surface,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
       
            ListTile(
              leading: const Icon(Icons.delete_outline, color: Colors.redAccent),
              title: const Text('Delete', style: TextStyle(color: Colors.redAccent)),
              onTap: () => Navigator.pop(sheetContext, 'delete'),
            ),
          ],
        ),
      ),
    );
    final action = await Navigator.of(context).push(route);
    await route.completed;
    if (!mounted || current != category) return;
    final index = category.events.indexOf(event);
    if (index < 0) return;
    if (action == 'rename') {
      startEdit(index);
    } else if (action == 'delete') {
      if (!saveEdit()) return;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: surface,
          title: const Text('Delete event?'),
          content: Text('Delete "$event" permanently?'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
            TextButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Delete', style: TextStyle(color: Colors.redAccent))),
          ],
        ),
      );
      if (!mounted || confirmed != true || current != category || closing) return;
      final eventId = _serverEventIds[category.id]?[event.trim().toLowerCase()];
      if (eventId != null && eventId.isNotEmpty) {
        setState(() {
          closing = true;
          _mutatingCategory = category;
          _mutatingEventName = event;
        });
        context.read<ProjectEventBloc>().add(DeleteProjectEvent(loginUserId: widget.loginUserId, eventId: eventId));
      } else if (_serverEventNames[category.id]?.contains(event.trim().toLowerCase()) ?? false) {
        error('Unable to delete event: event ID is missing.');
      } else {
        setState(() => category.events.remove(event));
        save();
        _focusEmptyList();
      }
    }
  }

  bool saveEdit() {
    if (editing == null || current == null) return true;
    final value = editText.text.trim();
    if (value.isEmpty) {
      error('Enter event name');
      return false;
    }
    if (current!.events.asMap().entries.any(
      (e) => e.key != editing && e.value.toLowerCase() == value.toLowerCase(),
    )) {
      error('Event already exists');
      return false;
    }
    final originalName = current!.events[editing!];
    final oldName = originalName.trim().toLowerCase();
    if (originalName == value) {
      setState(() { editing = null; editText.clear(); });
      return true;
    }
    final eventId = _serverEventIds[current!.id]?[oldName];
    if (eventId != null && eventId.isNotEmpty) {
      setState(() {
        closing = true;
        _mutatingCategory = current;
        _mutatingEventName = originalName;
        _updatedEventName = value;
      });
      context.read<ProjectEventBloc>().add(UpdateProjectEvent(loginUserId: widget.loginUserId, eventId: eventId, eventName: value));
      return false;
    }
    if (_serverEventNames[current!.id]?.contains(oldName) ?? false) {
      error('Unable to update event: event ID is missing.');
      return false;
    }
    final flags = _serverEventDefaults[current!.id];
    final flag = flags?.remove(oldName);
    if (flag != null) flags![value.toLowerCase()] = flag;
    setState(() {
      current!.events[editing!] = value;
      editing = null;
      editText.clear();
    });
    FocusManager.instance.primaryFocus?.unfocus();
    save();
    return true;
  }

  void reorder(int oldIndex, int newIndex) {
    if (closing || isCategorySubmitting) return;
    if (newIndex > oldIndex) newIndex--;
    if (oldIndex == newIndex) return;
    setState(() {
      final item = current!.events.removeAt(oldIndex);
      current!.events.insert(newIndex, item);
      if (editing != null) {
        if (editing == oldIndex)
          editing = newIndex;
        else if (oldIndex < editing! && editing! <= newIndex)
          editing = editing! - 1;
        else if (newIndex <= editing! && editing! < oldIndex)
          editing = editing! + 1;
      }
    });
    save();
  }

  Future<void> done() async {
    if (closing || loading || loadFailed || newCategory || isCategorySubmitting)
      return;
    if (!saveEdit()) return;
    if (addText.text.trim().isNotEmpty && !addEvents(refocus: false)) return;

    final eventData = <EventDataItem>[
      for (final category in categories)
        for (final name in category.events)
          if (!(_serverEventNames[category.id]?.contains(name.trim().toLowerCase()) ?? false))
          EventDataItem(eventCategoryId: category.id, eventName: name.trim()),
    ];
    if (eventData.isEmpty) {
      error('Please add at least one event');
      return;
    }
    if (widget.loginUserId.trim().isEmpty ||
        widget.projectId.trim().isEmpty ||
        eventData.any(
          (e) => e.eventCategoryId.trim().isEmpty || e.eventName.isEmpty,
        )) {
      error('Invalid user, project, category or event name');
      return;
    }
    final bloc = context.read<ProjectEventBloc>();
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => closing = true);
    try {
      await save();
    } catch (_) {
      if (!mounted) return;
      setState(() => closing = false);
      error('Unable to save draft. Please try again.');
      return;
    }
    if (!mounted) return;
    bloc.add(
      SubmitEventDataEvent(
        loginUserId: widget.loginUserId,
        projectId: widget.projectId,
        eventData: eventData,
      ),
    );
  }

  Future<void> _finishSubmission() async {
    // Clear only submitted active categories; keep inactive drafts.
    final submittedIds = categories.map((c) => c.id).toSet();
    setState(() {
      for (final category in categories) {
        category.events.clear();
      }
      _cachedCategories.removeWhere((c) => submittedIds.contains(c.id));
      editing = null;
      addText.clear();
      editText.clear();
    });
    var cleanupFailed = false;
    try {
      await save();
    } catch (_) {
      cleanupFailed = true;
    }
    if (!mounted) return;
    if (cleanupFailed) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Events submitted, but draft cleanup failed. Do not resubmit old drafts.'),
          backgroundColor: Colors.orange,
        ),
      );
    }
    setState(() => closing = false);
    if (_exitAfterSubmission) {
      _exitAfterSubmission = false;
      _returnToWorkspace();
    } else {
      _popPrevious(true);
    }
  }

  Future<bool> _requestWorkspace([int destination = 1]) =>
      _requestExit(destination: destination);

  Future<bool> _requestExit({int destination = 1, bool previous = false}) async {
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return true;
    if (loading || closing || isCategorySubmitting || _promptingExit) return false;
    _exitDestination = destination;
    _exitToPrevious = previous;
    final changed = _categoryAdded || _localSnapshot() != _initialSnapshot ||
        addText.text.trim().isNotEmpty || categoryText.text.trim().isNotEmpty ||
        (editing != null && current != null &&
            editText.text.trim() != current!.events[editing!]);
    if (!changed) {
      _returnToWorkspace();
      return false;
    }
    _promptingExit = true;
    final saveChanges = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Save changes?'),
        content: const Text('Do you want to save your event changes?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Yes')),
        ],
      ),
    );
    _promptingExit = false;
    if (!mounted || saveChanges == null) return false;
    if (saveChanges) {
      if (newCategory && categoryText.text.trim().isNotEmpty) {
        _exitAfterCategory = true;
        createCategory();
        if (!isCategorySubmitting) _exitAfterCategory = false;
      } else if (_categoryAdded && editing == null && addText.text.trim().isEmpty &&
          !categories.any((c) => c.events.any((name) =>
              !(_serverEventNames[c.id]?.contains(name.trim().toLowerCase()) ?? false)))) {
        _returnToWorkspace();
      } else {
        if (newCategory && categoryText.text.trim().isEmpty) {
          setState(() => newCategory = false);
        }
        _exitAfterSubmission = true;
        await done();
        if (mounted && !closing) _exitAfterSubmission = false;
      }
      return false;
    }
    try {
      await pendingSave.catchError((Object _) {});
      final preferences = await SharedPreferences.getInstance();
      final restored = _originalDraft == null
          ? await preferences.remove(keyName)
          : await preferences.setString(keyName, _originalDraft!);
      if (!restored) throw StateError('Could not restore event draft');
      if (mounted) _returnToWorkspace();
    } catch (_) {
      error('Could not discard changes. Please try again.');
    }
    return false;
  }

  void _returnToWorkspace() {
    if (_exitToPrevious) {
      _popPrevious();
      return;
    }
    final workspace = _workspaceScope;
    if (workspace == null) {
      context.go(AppRouter.me);
      return;
    }
    Navigator.of(context).popUntil((route) => route.isFirst);
    workspace.goToDestination(_exitDestination);
  }

  void _popPrevious([bool? result]) {
    setState(() => _allowPop = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pop(result);
    });
  }

  InputDecoration field(String hint) => InputDecoration(
    hintText: hint,
    hintStyle: TextStyle(color: muted),
    filled: true,
    fillColor: surface,
    contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(11),
      borderSide: BorderSide(color: border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(11),
      borderSide: BorderSide(color: border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(11),
      borderSide: BorderSide(
        color: context.accentColor(primaryAccent),
        width: 1.7,
      ),
    ),
  );
  @override
  Widget build(BuildContext context) {
    final c = current;
    final creating = newCategory || c == null;
    final canAddEvents = !creating && !closing && !isCategorySubmitting && !_loadingExistingEvents && _existingEventsError == null;
    final accent = context.accentColor(primaryAccent);
    final inputFill = context.backgroundColor(const Color(0xFF123449));
    final help = TextStyle(fontSize: 12, color: muted);

    Widget button(
      String label,
      VoidCallback? onPressed, {
      double? height = 50,
    }) => SizedBox(
      height: height,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: WhiteAppTheme.isEnabled(context)
              ? Colors.white
              : AppColors.primaryText,
          padding: const EdgeInsets.symmetric(horizontal: 24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
      ),
    );

    InputDecoration input(String hint) =>
        field(hint).copyWith(fillColor: inputFill);

    return BlocListener<ProjectEventBloc, ProjectEventState>(
      listener: projectEventListener,
      child: PopScope(
        canPop: _allowPop,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop) _requestExit(previous: true);
        },
        child: Scaffold(
          backgroundColor: bg,
          appBar: CustomAppBar(
            backgroundColor: bg,
            title: 'Events',
            onBackPressed: () => _requestExit(previous: true),
            subtitle: widget.projectName,
            actions: [
              TextButton(
                onPressed:
                    (loading ||
                        closing ||
                        loadFailed ||
                        creating ||
                        isCategorySubmitting)
                    ? null
                    : () {
                        _exitDestination = 1;
                        _exitToPrevious = false;
                        done();
                      },
                child: Text(
                  closing ? 'Saving...' : 'Save & exit',
                  style: TextStyle(
                    color:
                        creating ||
                            loading ||
                            closing ||
                            loadFailed ||
                            isCategorySubmitting
                        ? muted
                        : accent,
                  ),
                ),
              ),
            ],
          ),
          body: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: loading
                      ? Center(child: CircularProgressIndicator(color: accent))
                      : ReorderableListView.builder(
                          padding: const EdgeInsets.fromLTRB(14, 22, 14, 35),
                          header: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (loadFailed && c != null)
                                TextButton(
                                  onPressed: load,
                                  child: const Text(
                                    'Could not load categories. Retry',
                                  ),
                                ),
                              if (creating) ...[
                                Text(
                                  'Category name',
                                  style: TextStyle(
                                    fontSize: 15,
                                    color: white,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: TextField(
                                        controller: categoryText,
                                        focusNode: _categoryFocus,
                                        enabled:
                                            !isCategorySubmitting && !closing,
                                        textInputAction: TextInputAction.done,
                                        onSubmitted: (_) => createCategory(),
                                        textCapitalization:
                                            TextCapitalization.words,
                                        style: TextStyle(color: white),
                                        decoration: input('e.g. Quality'),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    button(
                                      isCategorySubmitting
                                          ? 'Wait...'
                                          : 'Create',
                                      isCategorySubmitting || closing
                                          ? null
                                          : createCategory,
                                    ),
                                  ],
                                ),
                                if (c != null)
                                  TextButton(
                                    onPressed: isCategorySubmitting
                                        ? null
                                        : () => setState(() {
                                            newCategory = false;
                                            categoryText.clear();
                                          }),
                                    child: Text(
                                      'Cancel',
                                      style: TextStyle(color: accent),
                                    ),
                                  ),
                              ] else ...[
                                Row(
                                  children: [
                                    Expanded(
                                      child: PopupMenuButton<int>(
                                        tooltip: 'Select category',
                                        enabled:
                                            !closing && !isCategorySubmitting,
                                        initialValue: selected,
                                        onSelected: selectCategory,
                                        position: PopupMenuPosition.under,
                                        color: surface,
                                        itemBuilder: (_) => [
                                          for (final (index, category)
                                              in categories.indexed)
                                            CheckedPopupMenuItem<int>(
                                              value: index,
                                              checked: index == selected,
                                              child: Text(
                                                category.name,
                                                style: TextStyle(color: white),
                                              ),
                                            ),
                                        ],
                                        child: Container(
                                          height: 48,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                          ),
                                          decoration: BoxDecoration(
                                            color: surface,
                                            borderRadius: BorderRadius.circular(
                                              11,
                                            ),
                                          ),
                                          child: Row(
                                            children: [
                                              Text(
                                                'Category: ',
                                                style: TextStyle(color: muted),
                                              ),
                                              Expanded(
                                                child: Text(
                                                  c!.name,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    color: white,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ),
                                              Icon(
                                                Icons.keyboard_arrow_down,
                                                color: white,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: closing || isCategorySubmitting
                                          ? null
                                          : () {
                                              setState(
                                                () => newCategory = true,
                                              );
                                              WidgetsBinding.instance
                                                  .addPostFrameCallback((_) {
                                                    if (mounted &&
                                                        newCategory &&
                                                        !closing) {
                                                      _categoryFocus
                                                          .requestFocus();
                                                    }
                                                  });
                                            },
                                      child: Text(
                                        '+ New',
                                        style: TextStyle(color: accent),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 20),
                                IntrinsicHeight(
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      Expanded(
                                        child: TextField(
                                          controller: addText,
                                          focusNode: _eventFocus,
                                          enabled: canAddEvents,
                                          minLines: 2,
                                          maxLines: 5,
                                          style: TextStyle(
                                            color: white,
                                            fontSize: 15,
                                          ),
                                          decoration: input('New event...'),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      button(
                                        'Add',
                                        canAddEvents ? addEvents : null,
                                        height: null,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 25),
                                if (_loadingExistingEvents)
                                  const Center(child: CircularProgressIndicator())
                                else if (_existingEventsError != null)
                                  TextButton(onPressed: _loadExistingEvents, child: Text('$_existingEventsError Tap to retry.'))
                              ],
                            ],
                          ),
                          footer: !creating && c!.events.any((event) => _canModifyEvent(c, event))
                              ? Padding(
                                  padding: const EdgeInsets.only(top: 12),
                                  child: Text(
                                    'Long-press to delete event.',
                                    style: TextStyle(color: muted, fontSize: 12),
                                  ),
                                )
                              : null,
                          buildDefaultDragHandles: false,
                          itemCount: creating ? 0 : c!.events.length,
                          onReorder: reorder,
                          proxyDecorator: (child, index, animation) =>
                              Material(color: surface, child: child),
                          itemBuilder: (context, index) {
                            final event = c!.events[index];
                            final isEditing = editing == index;
                            final canModify = _canModifyEvent(c, event);
                            return Container(
                              key: ValueKey('${c.id}_$event'),
                              constraints: const BoxConstraints(minHeight: 60),
                              decoration: BoxDecoration(
                                border: Border(
                                  bottom: BorderSide(color: border),
                                ),
                              ),
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onLongPress: isEditing || !canModify
                                    ? null
                                    : () => _showEventActions(c, event),
                                child: Row(
                                children: [
                                  ReorderableDragStartListener(
                                    index: index,
                                    enabled:
                                        c.events.length > 1 &&
                                        !isEditing &&
                                        !isCategorySubmitting &&
                                        !closing,
                                    child: Padding(
                                      padding: const EdgeInsets.all(10),
                                      child: Icon(
                                        Icons.drag_indicator,
                                        color: muted,
                                        size: 21,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: isEditing
                                        ? TextField(
                                            controller: editText,
                                            focusNode: _editFocus,
                                            textInputAction:
                                                TextInputAction.done,
                                            onSubmitted: (_) => saveEdit(),
                                            style: TextStyle(color: white),
                                            decoration: input('Event name'),
                                          )
                                        : Text(
                                            event,
                                            style: TextStyle(
                                              color: white,
                                              fontSize: 14,
                                            ),
                                          ),
                                  ),
                                  if (isEditing)
                                    IconButton(
                                      tooltip: 'Cancel edit',
                                      onPressed: closing ? null : () => setState(() {
                                        editing = null;
                                        editText.clear();
                                      }),
                                      icon: const Icon(Icons.close),
                                    ),
                                  if (canModify) TextButton(
                                    onPressed: isCategorySubmitting || closing
                                        ? null
                                        : isEditing
                                        ? saveEdit
                                        : () => startEdit(index),
                                    child: Text(
                                      isEditing ? 'Save' : 'Edit',
                                      style: TextStyle(color: accent),
                                    ),
                                  ),
                                ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
