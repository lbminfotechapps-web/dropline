import 'package:dropline/core/theme/app_theme.dart';
import 'dart:async';
import 'dart:io';
import 'package:dropline/features/event/domain/entities/event_draft_scope.dart';
import 'package:dropline/features/event/domain/entities/event_submission.dart';
import 'package:dropline/features/event/domain/usecases/save_event_usecase.dart';
import 'package:dropline/features/event/domain/usecases/load_event_options.dart';
import 'package:dropline/core/utility/widgets/appbar.dart';

import 'package:dropline/features/event/presentation/pages/event_area.dart';
import 'package:image_picker/image_picker.dart';
import 'package:dropline/core/di/global_di.dart';
import 'package:dropline/core/secure_storage/secure_storage.dart';
import 'package:dropline/features/pdf_editor_page.dart';
import '../../data/repositories/event_draft_store.dart';
import '../widgets/event_attachment_preview.dart';
import 'photo_editor_page.dart';
import 'event_camera_page.dart';
import 'package:dropline/core/api_constant/dio_client.dart';
import 'package:dropline/features/event/data/datasources/time_slot_remote_datasource.dart';

import 'package:dropline/core/router/app_router.dart';
import 'package:go_router/go_router.dart';

import '../widgets/audio_recorder_dialog.dart';

import 'package:dropline/core/theme/appcolors.dart';
import 'package:dropline/core/theme/app_text_styles.dart';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AddEventPage extends StatefulWidget {
  const AddEventPage({
    super.key,
    required this.projectId,
    required this.projectName,
    this.isPersonal = false,
    this.hideAddEvent = false,
    this.returnToCaller = false,
    this.onCamera,
    this.onRecordAudio,
    this.timeSlotDataSource,
    this.draftStore,
    this.hierarchyRepository,
    this.onApplyEvent,
  });
  final String projectId;
  final String projectName;
  final bool isPersonal;
  final bool hideAddEvent;
  final bool returnToCaller;

  final VoidCallback? onCamera;
  final VoidCallback? onRecordAudio;

  final TimeSlotRemoteDataSource? timeSlotDataSource;
  final EventDraftStore? draftStore;
  final EventHierarchyRepository? hierarchyRepository;
  final Future<void> Function(
    EventDraftScope scope,
    EventHierarchySelection selection,
  )?
  onApplyEvent;

  @override
  State<AddEventPage> createState() => _AddEventPageState();
}

class _AddEventPageState extends State<AddEventPage> {
  static const _canvas = AppColors.background;
  static const _ink = AppColors.textPrimary;
  static const _muted = AppColors.textSecondary;
  static const _line = AppColors.border;
  static const _green = AppColors.primary;
  static const _backButtonSize = 44.0;
  static const _actionSpacing = 8.0;
  static const _actionBorderRadius = BorderRadius.all(Radius.circular(20));

  final _noteController = TextEditingController();
  final _noteFocus = FocusNode();
  final _timelineScroll = ScrollController();
  bool _timelinePositioned = false;
  late final EventDraftStore _store;
  EventHierarchyRepository? _projectHierarchy;
  EventHierarchyRepository get _hierarchyRepository =>
      widget.hierarchyRepository ??
      (_projectHierarchy ??= EventHierarchyRepository.projectAreas(
        projectId: _projectId,
        loadEvents: (categoryId) =>
            _eventOptions.events(_userId, _projectId, categoryId),
        loadAreas: () => _eventOptions.areas(_userId, _projectId),
        loadCategories: () => _eventOptions.categories(_userId, _projectId),
      ));

  LoadEventOptions get _eventOptions {
    if (_userId.isEmpty || _userId == 'local') {
      throw StateError('Sign in to load event options.');
    }
    if (_projectId.isEmpty) throw StateError('No clock-in project found.');
    return sl<LoadEventOptions>();
  }

  bool _eventFlowOpen = false;
  bool _editingTag = false;
  bool _cameraOpen = false;
  bool _noteVoiceOpen = false;
  bool _voiceActive = false;
  final _recorderKey = GlobalKey<AudioRecorderDialogState>();
  final _cameraActions = EventCameraActions();
  EventHierarchySelection? _pendingHierarchy;
  final _draftDate = DateTime.now();
  List<EventDraftItem> _items = [];
  bool _attachmentValidationAttempted = false;
  final Set<String> _selectedItemIds = {};
  final Map<String, Set<String>> _unsentItemIds = {};
  bool _leaving = false;

  void _markUnsent(String id) {
    _unsentItemIds.putIfAbsent(_timeSlots[_selectedTime].id, () => {}).add(id);
  }

  bool get _hasAttachment => _items.any(
    (item) =>
        _selectedItemIds.contains(item.id) &&
        (item.type == EventItemType.photo ||
            item.type == EventItemType.pdf ||
            item.type == EventItemType.audio ||
            (item.type == EventItemType.note && item.text.trim().isNotEmpty)),
  );

  bool get _attachmentInvalid =>
      _attachmentValidationAttempted && !_hasAttachment;

  String _userId = 'local';
  String? _punchProjectId;
  String? _punchProjectName;
  String get _projectId => widget.projectId.trim().isNotEmpty
      ? widget.projectId.trim()
      : _punchProjectId ?? '';
  String get _draftProjectName => widget.projectId.trim().isNotEmpty
      ? widget.projectName.trim()
      : _punchProjectName ?? widget.projectName.trim();
  String get _projectName => _draftProjectName;

  bool _loadingDraft = true;
  String? _draftError;
  bool _saveFailed = false;
  int _pendingSaves = 0;
  int _draftVersion = 0;
  File? _previewFile;
  int _previewVersion = 0;

  String get _scope => EventDraftStore.scope(
    userId: _userId,
    project: _draftProjectName,
    date: _draftDate,
    slotId: _timeSlots[_selectedTime].id,
  );

  EventDraftItem? get _selectedItem =>
      _selectedCard >= 0 && _selectedCard < _items.length
      ? _items[_selectedCard]
      : null;
  bool get _canEdit =>
      !_eventFlowOpen &&
      !_loadingDraft &&
      !_picking &&
      _draftError == null &&
      _timeSlots.isNotEmpty;
  int _selectedTime = 0;
  List<TimeSlot> _timeSlots = [];
  final Set<String> _slotsWithData = {};
  bool _loadingTimeSlots = true;
  bool _timeSlotsFailed = false;
  int _selectedCard = -1;
  bool _picking = false;

  String _timeLabel(int index) {
    return _timeSlots.isEmpty ? '--:--' : _timeSlots[index].time;
  }

  @override
  void initState() {
    super.initState();
    _store = widget.draftStore ?? EventDraftStore();
    _initialise();
  }

  EventDraftScope get _eventDraftScope {
    if (_timeSlots.isEmpty) {
      throw StateError('No time slot selected');
    }

    return EventDraftScope(
      userId: _userId,
      projectId: _projectId,
      date: _draftDate,
      timeSlotId: _timeSlots[_selectedTime].id,
      selectedItemIds: Set<String>.unmodifiable(_selectedItemIds),
    );
  }

  Future<void> _loadPunchProject(SecureStorage storage) async {
    try {
      final punches = await storage.readPunchInResult();
      if (!mounted) return;
      for (final punch in punches) {
        final projectId = punch.projectId.trim();
        if (punch.userId.trim() != _userId || projectId.isEmpty) continue;

        final projectName = punch.projectName.trim();
        setState(() {
          _punchProjectId = projectId;
          _punchProjectName = projectName.isEmpty ? null : projectName;
        });
        return;
      }
    } catch (_) {
      // The route can still supply the project if stored punch data is unreadable.
    }
  }

  Future<void> _initialise() async {
    try {
      if (sl.isRegistered<SecureStorage>()) {
        final storage = sl<SecureStorage>();
        final login = await storage.readLoginResponse();
        if (!mounted) return;
        if (login != null && login.result.isNotEmpty) {
          _userId = login.result.first.userId.trim();
          if (_userId.isNotEmpty) await _loadPunchProject(storage);
        }
      }
      if (!mounted) return;
      await _recoverCamera();
      if (mounted) await _loadTimeSlots();
    } catch (_) {
      if (mounted) {
        setState(() {
          _loadingTimeSlots = false;
          _loadingDraft = false;
          _draftError =
              'Unable to load saved user details. Reopen this screen to retry.';
        });
      }
    }
  }

  Future<void> _loadTimeSlots() async {
    setState(() {
      _loadingTimeSlots = true;
      _timeSlotsFailed = false;
    });
    try {
      List<TimeSlot> slots;
      try {
        slots =
            await (widget.timeSlotDataSource ??
                    TimeSlotRemoteDataSource(DioClient().client))
                .getTimeSlots();
        unawaited(_store.cacheSlots(slots).catchError((Object _) {}));
      } catch (_) {
        slots = await _store.cachedSlots();
        if (slots.isEmpty) rethrow;
      }
      if (!mounted) return;
      final now = DateTime.now();
      final currentMinutes = now.hour * 60 + now.minute;
      var selected = 0;
      var latestMinutes = -1;
      for (var index = 0; index < slots.length; index++) {
        final minutes = _slotMinutes(slots[index].time);
        if (minutes == null) continue;
        if (minutes <= currentMinutes && minutes > latestMinutes) {
          selected = index;
          latestMinutes = minutes;
        }
      }
      setState(() {
        _timeSlots = slots;
        _selectedTime = selected;
        _loadingTimeSlots = false;
        _timelinePositioned = false;
      });
      if (slots.isNotEmpty) {
        await _loadDraft();
        unawaited(_loadSlotIndicators());
      } else {
        setState(() => _loadingDraft = false);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadingTimeSlots = false;
        _timeSlotsFailed = true;
        _loadingDraft = false;
      });
    }
  }

  int? _slotMinutes(String time) {
    final match = RegExp(
      r'^\s*(\d{1,2}):(\d{2})(?::\d{2})?\s*(AM|PM)?\s*$',
      caseSensitive: false,
    ).firstMatch(time);
    if (match == null) return null;
    var hour = int.parse(match.group(1)!);
    final minute = int.parse(match.group(2)!);
    final period = match.group(3)?.toUpperCase();
    if (minute > 59 ||
        hour > (period == null ? 23 : 12) ||
        (period != null && hour == 0)) {
      return null;
    }
    if (period != null) hour = hour % 12 + (period == 'PM' ? 12 : 0);
    return hour * 60 + minute;
  }

  Future<void> _loadSlotIndicators() async {
    final projectId = _projectId;
    final projectName = _draftProjectName;
    for (final slot in _timeSlots) {
      final scope = EventDraftStore.scope(
        userId: _userId,
        project: projectName,
        date: _draftDate,
        slotId: slot.id,
      );
      try {
        final items = await _store.load(scope);
        if (!mounted || _projectId != projectId) return;
        // The selected slot may have changed while its saved draft was loading.
        if (slot.id == _timeSlots[_selectedTime].id) continue;
        setState(() {
          if (items.isNotEmpty) {
            _slotsWithData.add(slot.id);
          } else {
            _slotsWithData.remove(slot.id);
          }
        });
      } catch (_) {
        // A failed indicator read must not prevent editing other slots.
      }
    }
  }

  Future<void> _loadDraft() async {
    final scope = _scope;
    final version = ++_draftVersion;
    setState(() {
      _loadingDraft = true;
      _draftError = null;
      _previewFile = null;
      _noteController.clear();
    });
    try {
      final items = await _store.load(scope);
      if (!mounted || version != _draftVersion) return;
      setState(() {
        if (items.isNotEmpty) {
          _slotsWithData.add(_timeSlots[_selectedTime].id);
        } else {
          _slotsWithData.remove(_timeSlots[_selectedTime].id);
        }
        _items = items;
        _selectedItemIds.removeWhere(
          (id) => !items.any((item) => item.id == id),
        );
        _attachmentValidationAttempted = false;
        _selectedCard = items.isEmpty ? -1 : 0;
        _loadingDraft = false;
      });
      if (items.isNotEmpty) await _selectItem(0);
    } catch (_) {
      if (!mounted || version != _draftVersion) return;
      setState(() {
        _loadingDraft = false;
        _draftError = 'Unable to read this draft. Tap to retry.';
      });
    }
  }

  Future<bool> _saveDraft() async {
    if (_timeSlots.isEmpty) return false;
    final scope = _scope;
    final slotId = _timeSlots[_selectedTime].id;
    final items = List<EventDraftItem>.of(_items);
    final version = ++_saveVersion;
    setState(() => _pendingSaves++);
    try {
      await _store.save(scope, items);
      if (mounted) {
        setState(() {
          if (items.isNotEmpty) {
            _slotsWithData.add(slotId);
          } else {
            _slotsWithData.remove(slotId);
          }
        });
      }
      if (mounted && version == _saveVersion) {
        setState(() => _saveFailed = false);
      }
      return true;
    } catch (_) {
      if (mounted) setState(() => _saveFailed = true);
      return false;
    } finally {
      if (mounted) setState(() => _pendingSaves--);
    }
  }

  int _saveVersion = 0;

  Future<void> _removeSelectedItem() async {
    final item = _selectedItem;
    if (item == null || !_canEdit || _pendingSaves > 0 || _saveFailed) return;
    final scope = _scope;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Permanently?'),
        content: const Text('Cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true ||
        !mounted ||
        scope != _scope ||
        _selectedItem?.id != item.id ||
        !_canEdit ||
        _pendingSaves > 0 ||
        _saveFailed)
      return;
    final removedIndex = _selectedCard;
    setState(() {
      _items.removeWhere((entry) => entry.id == item.id);
      _selectedItemIds.remove(item.id);
      _unsentItemIds[_timeSlots[_selectedTime].id]?.remove(item.id);
      _selectedCard = -1;
      _previewFile = null;
      _noteController.clear();
      _previewVersion++;
    });
    final nextPreview = _items.isEmpty
        ? null
        : _selectItem(removedIndex > 0 ? removedIndex - 1 : 0);
    await _saveDraft();
    if (nextPreview != null) await nextPreview;
  }

  Future<void> _selectTime(int index) async {
    if (!_canEdit || _saveFailed || _pendingSaves > 0) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _selectedTime = index;
      _pendingHierarchy = null;
    });
    await _loadDraft();
  }

  Future<void> _selectItem(int index) async {
    if (!_canEdit) return;
    final item = _items[index];
    final scope = _scope;
    final version = ++_previewVersion;
    FocusScope.of(context).unfocus();
    setState(() {
      _selectedCard = index;
      _previewFile = null;
      _noteController.text = item.type == EventItemType.note ? item.text : '';
    });
    if (item.type != EventItemType.note) {
      try {
        final file = await _store.file(scope, item);
        if (!mounted || version != _previewVersion || scope != _scope) return;
        setState(() => _previewFile = file);
      } catch (_) {
        if (mounted && version == _previewVersion) {
          setState(
            () => _draftError = 'Unable to open this attachment. Tap to retry.',
          );
        }
      }
    }
  }

  void _noteChanged(String value) {
    if (!_canEdit) return;
    if (_selectedItem?.type != EventItemType.note) {
      setState(() {
        _items.add(
          EventDraftItem(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            type: EventItemType.note,
            name:
                'Note ${_items.where((item) => item.type == EventItemType.note).length + 1}',
            text: value,
          ),
        );
        _selectedCard = _items.length - 1;
        _markUnsent(_items.last.id);
      });
    } else {
      setState(() {
        _items[_selectedCard] = _selectedItem!.withText(value);
        _markUnsent(_items[_selectedCard].id);
      });
    }
    unawaited(_saveDraft());
  }

  void _message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _addFiles(List<XFile> files, EventItemType type) async {
    final scope = _scope;
    for (final source in files) {
      final item = await _store.importFile(scope, source, type);
      if (!mounted) return;
      setState(() {
        _items.add(item);
        _markUnsent(item.id);
        _selectedCard = _items.length - 1;
        _noteController.clear();
      });
      final file = await _store.file(scope, item);
      if (mounted) setState(() => _previewFile = file);
      await _saveDraft();
    }
  }

  Future<void> _pickPdf() async {
    if (!_canEdit) return;
    setState(() => _picking = true);
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );
      if (!mounted) return;
      await _addFiles(
        result.map((file) => file.xFile).toList(),
        EventItemType.pdf,
      );
    } catch (_) {
      _message('Unable to attach files. Please try again.');
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _recoverCamera() async {
    if (!Platform.isAndroid) return;
    try {
      final scope = await _store.cameraScope();
      if (scope == null) return;
      final response = await ImagePicker().retrieveLostData();
      if (response.files != null) {
        final items = await _store.load(scope);
        for (final file in response.files!) {
          items.add(await _store.importFile(scope, file, EventItemType.photo));
        }
        await _store.save(scope, items);
      }
      await _store.rememberCameraScope(null);
    } catch (_) {
      _message('Unable to recover the last camera photo.');
    }
  }

  Future<void> _attachCameraPhotos(List<XFile> photos) async {
    final scope = _scope;
    final added = <EventDraftItem>[];
    for (final photo in photos) {
      added.add(await _store.importFile(scope, photo, EventItemType.photo));
    }
    final updated = [..._items, ...added];
    final preview = await _store.file(scope, added.last);
    await _store.save(scope, updated);
    if (!mounted) return;
    setState(() {
      _items = updated;
      for (final item in added) {
        _markUnsent(item.id);
      }
      _selectedCard = updated.length - 1;
      _previewFile = preview;
      _previewVersion++;
      _noteController.clear();
      _slotsWithData.add(_timeSlots[_selectedTime].id);
      _saveFailed = false;
    });
  }

  Future<void> _takePhoto() async {
    if (!_canEdit) return;
    FocusScope.of(context).unfocus();
    setState(() => _cameraOpen = true);
  }

  void _closeCamera() {
    setState(() => _cameraOpen = false);
  }

  Future<void> _attachInlinePhoto(List<XFile> photos) async {
    setState(() => _picking = true);
    try {
      await _attachCameraPhotos(photos);
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _editPhoto() async {
    final item = _selectedItem;
    final file = _previewFile;
    if (!_canEdit || item == null || file == null) return;
    final scope = _scope;
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => PhotoEditorPage(
          file: file,
          onSave: (bytes) => _store.replaceFile(scope, item, bytes),
        ),
      ),
    );
    if (saved == true) {
      await FileImage(file).evict();
      if (!mounted) return;
      setState(() => _previewVersion++);
    }
  }

  Future<void> _editPdf() async {
    final item = _selectedItem;
    final file = _previewFile;
    if (!_canEdit || item == null || file == null) return;
    final scope = _scope;
    try {
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      final saved = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => PdfEditorPage(
            initialBytes: bytes,
            fileName: item.name,
            onSave: (bytes) => _store.replaceFile(scope, item, bytes),
          ),
        ),
      );
      if (saved == true && mounted) {
        setState(() => _previewVersion++);
      }
    } catch (_) {
      _message('Unable to open PDF. Please try again.');
    }
  }

  Future<void> _completeEvent() async {
    if (_eventFlowOpen) return;

    FocusScope.of(context).unfocus();

    setState(() => _attachmentValidationAttempted = true);
    if (_attachmentInvalid) {
      return;
    }

    debugPrint('========== ADD EVENT CLICKED ==========');

    setState(() {
      _eventFlowOpen = true;
    });

    try {
      final selection = await EventHierarchySheet.show(
        context,
        projectName: _projectName,
        repository: _hierarchyRepository,
        initialSelection: _pendingHierarchy,
      );

      if (!mounted || selection == null) return;

      _pendingHierarchy = selection;

      debugPrint('========== SELECTED EVENT ==========');
      debugPrint('Area ID: ${selection.areaId}');
      debugPrint('Area Path: ${selection.fullPath}');
      debugPrint('Category: ${selection.category.name}');
      debugPrint('Category ID: ${selection.category.id}');
      debugPrint('Event: ${selection.event.name}');
      debugPrint('Event ID: ${selection.event.id}');
      debugPrint('Payload: ${selection.toJson()}');

      if (_userId.isEmpty || _userId == 'local') {
        _message('User ID not found.');
        return;
      }

      if (_projectId.isEmpty) {
        _message('Project ID not found.');
        return;
      }

      if (_timeSlots.isEmpty) {
        _message('Time slot not found.');
        return;
      }

      final scope = _eventDraftScope;

      final saved = await _saveDraft();

      if (!mounted) return;

      if (!saved) {
        _message('Unable to save draft.');
        return;
      }

      final apply = widget.onApplyEvent;

      if (apply != null) {
        await apply(scope, selection);
      } else {
        await _submitEvent(scope, selection);
      }
      if (!mounted) return;

      _pendingHierarchy = null;
      setState(() {
        _unsentItemIds[scope.timeSlotId]?.removeAll(scope.selectedItemIds!);
        _selectedItemIds.removeAll(scope.selectedItemIds!);
        _attachmentValidationAttempted = false;
      });
    } catch (e, stackTrace) {
      debugPrint('ADD EVENT ERROR: $e');
      debugPrintStack(stackTrace: stackTrace);

      if (mounted) {
        _message('Unable to add event: $e');
      }
    } finally {
      if (mounted) {
        setState(() {
          _eventFlowOpen = false;
        });
      }
    }
  }

  Future<void> _submitEvent(
    EventDraftScope scope,
    EventHierarchySelection? selection,
  ) async {
    final draftKey = EventDraftStore.scope(
      userId: scope.userId,
      project: _draftProjectName,
      date: scope.date,
      slotId: scope.timeSlotId,
    );
    final selectedIds = scope.selectedItemIds!;
    final sourceItems = scope.timeSlotId == _timeSlots[_selectedTime].id
        ? _items
        : await _store.load(draftKey);
    final items = sourceItems
        .where((item) => selectedIds.contains(item.id))
        .toList();
    final notes = <String>[];
    final attachments = <EventSubmissionAttachment>[];

    for (final item in items) {
      if (item.type == EventItemType.note) {
        final note = item.text.trim();
        if (note.isNotEmpty) notes.add(note);
      } else {
        if (item.fileName == null) {
          throw StateError('Attachment "${item.name}" is missing.');
        }
        final file = await _store.file(draftKey, item);
        if (!await file.exists()) {
          throw StateError('Attachment "${item.name}" is missing.');
        }
        attachments.add(
          EventSubmissionAttachment(path: file.path, name: item.name),
        );
      }
    }

    final inpunchId = sl.isRegistered<SecureStorage>()
        ? (await sl<SecureStorage>().getInPunchId()).trim()
        : '';
    await sl<SaveEventUsecase>()(
      EventSubmission(
        scope: scope,
        inpunchId: inpunchId,
        areaIds: selection?.path.map((area) => area.id).toList(),
        categoryId: selection?.category.id,
        eventId: selection?.event.id,
        notes: notes,
        attachments: attachments,
      ),
    );
  }

  Future<void> _leavePage() async {
    if (_leaving) return;
    if (_noteVoiceOpen) {
      await _closeNoteVoice();
      return;
    }
    if (_eventFlowOpen ||
        _pendingSaves > 0 ||
        _picking ||
        _loadingDraft ||
        _saveFailed) {
      _message(
        _saveFailed
            ? 'Your changes are not saved. Tap Retry before leaving.'
            : 'Please wait while your changes are saved.',
      );
      return;
    }
    setState(() => _leaving = true);
    try {
      for (final entry in _unsentItemIds.entries) {
        if (entry.value.isEmpty) continue;
        if (_userId.isEmpty || _userId == 'local' || _projectId.isEmpty) {
          throw StateError('User or project ID not found.');
        }
        final scope = EventDraftScope(
          userId: _userId,
          projectId: _projectId,
          date: _draftDate,
          timeSlotId: entry.key,
          selectedItemIds: Set.of(entry.value),
        );
        await _submitEvent(scope, null);
        entry.value.clear();
      }
      if (mounted) {
        if (widget.returnToCaller && context.canPop()) {
          context.pop();
        } else {
          context.go(AppRouter.punchOut, extra: widget.isPersonal);
        }
      }
    } catch (e) {
      _message('Unable to save event: $e');
    } finally {
      if (mounted) setState(() => _leaving = false);
    }
  }

  @override
  void dispose() {
    _timelineScroll.dispose();
    _noteController.dispose();
    _noteFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final keyboardVisible =
        !_editingTag && MediaQuery.viewInsetsOf(context).bottom > 0;
    final noteSelected =
        !_cameraOpen && _selectedItem?.type == EventItemType.note;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value:
          (WhiteAppTheme.isEnabled(context)
                  ? SystemUiOverlayStyle.dark
                  : SystemUiOverlayStyle.light)
              .copyWith(
                statusBarColor: AppColors.transparent,
                systemNavigationBarColor: context.backgroundColor(_canvas),
              ),
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop) {
            _leavePage();
          }
        },
        child: Scaffold(
          // backgroundColor: _canvas,jy
          backgroundColor: context.backgroundColor(AppColors.background),
          resizeToAvoidBottomInset: !_editingTag,
          appBar: _noteVoiceOpen || keyboardVisible
              ? null
              : CustomAppBar(
                  title: 'Add event',
                  subtitle: _projectName,
                  onBackPressed: _leavePage,
                ),
          body: SafeArea(
            child: _noteVoiceOpen
                ? _buildNoteVoiceScreen()
                : Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (!keyboardVisible) ...[
                          if (!noteSelected)
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 8,
                                ),
                                child: Container(
                                  clipBehavior: Clip.antiAlias,
                                  decoration: BoxDecoration(
                                    color: context.surfaceColor(
                                      AppColors.surface,
                                    ),
                                    borderRadius: _actionBorderRadius,
                                  ),
                                  child: _cameraOpen
                                      ? EventCameraPage(
                                          onConfirm: _attachInlinePhoto,
                                          onClose: _closeCamera,
                                          inline: true,
                                          actions: _cameraActions,
                                        )
                                      : _selectedItem == null
                                      ? _buildSitePrompt()
                                      : _buildPreviewCard(),
                                ),
                              ),
                            ),
                          if (noteSelected && _draftError != null)
                            _buildSitePrompt(),
                        ],
                        Flexible(
                          key: const ValueKey('event-composer-area'),
                          flex: noteSelected ? 1 : 0,
                          fit: FlexFit.tight,
                          child: _buildComposer(keyboardVisible, noteSelected),
                        ),
                      ],
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  Future<void> _closeNoteVoice() async {
    if (_voiceActive &&
        !(await (_recorderKey.currentState?.finish() ?? Future.value(false))))
      return;
    if (!mounted) return;
    FocusScope.of(context).unfocus();
    setState(() => _noteVoiceOpen = false);
  }

  Widget _buildNoteVoiceScreen() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconButton(
                color: context.foregroundColor(AppColors.textPrimary),
                onPressed: _closeNoteVoice,
                icon: const Icon(Icons.arrow_back_ios_new, size: 18),
              ),
              Expanded(
                child: Text(
                  'Note & voice',
                  style: context.themedText(AppTextStyles.titleSmall),
                ),
              ),
              if (_selectedItem?.type == EventItemType.note)
                _buildDeleteNoteButton(),
            ],
          ),
          Expanded(
            child: ListView(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: context.surfaceColor(AppColors.surface),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: context.borderColor(_line)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Write',
                        style: context.themedText(AppTextStyles.bodyMedium),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(height: 180, child: _buildNoteField()),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: context.surfaceColor(AppColors.surface),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: context.borderColor(_line)),
                  ),
                  child: Column(
                    children: [
                      AudioRecorderDialog(
                        key: _recorderKey,
                        onActiveChanged: (active) =>
                            setState(() => _voiceActive = active),
                        onAttach: (path) =>
                            _addAudioPreservingNote([XFile(path)]),
                      ),
                      TextButton.icon(
                        onPressed: _pickAudio,
                        style: TextButton.styleFrom(
                          foregroundColor: context.appColors.textSecondary,
                        ),
                        icon: const Icon(Icons.attach_file),
                        label: const Text('Choose audio file'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: context.appColors.buttonPrimary,
              foregroundColor: context.appColors.buttonText,
            ),
            onPressed: _closeNoteVoice,
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _pickAudio() async {
    try {
      final files = await FilePicker.pickFiles(type: FileType.audio);
      if (mounted)
        await _addAudioPreservingNote(files.map((file) => file.xFile).toList());
    } catch (_) {
      _message('Unable to attach audio. Please try again.');
    }
  }

  Future<void> _addAudioPreservingNote(List<XFile> files) async {
    final noteId = _selectedItem?.type == EventItemType.note
        ? _selectedItem!.id
        : null;
    final text = _noteController.text;
    await _addFiles(files, EventItemType.audio);
    if (!mounted) return;
    setState(() {
      _noteController.text = text;
      if (noteId != null) {
        _selectedCard = _items.indexWhere((item) => item.id == noteId);
      } else {
        _selectedCard = -1;
      }
    });
  }

  Widget _buildSitePrompt() {
    if (_draftError != null) {
      return Center(
        child: TextButton(
          onPressed: _timeSlots.isEmpty ? null : _loadDraft,
          child: Text(_draftError!, textAlign: TextAlign.center),
        ),
      );
    }

    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 24),
        child: Text(
          '''What's happening on site?''',
          textAlign: TextAlign.center,
          style: context.themedText(AppTextStyles.titleLarge),
        ),
      ),
    );
  }

  Widget _buildComposer(bool editingNote, bool noteSelected) {
    return Column(
      key: const ValueKey('event-composer'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (noteSelected)
          Align(
            alignment: Alignment.centerRight,
            child: _buildDeleteNoteButton(),
          ),
        if (noteSelected) Expanded(child: _buildNoteField()),
        if (editingNote)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _noteFocus.unfocus,
              child: const Text('Done'),
            ),
          )
        else ...[
          if (_items.isNotEmpty) _buildEventItems(),
          _buildTimeline(),
          const SizedBox(height: 8),
          if (_attachmentInvalid)
            const Padding(
              padding: EdgeInsets.only(bottom: 6),
              child: Text(
                'Add and select at least one image, PDF, note or audio.',
                style: AppTextStyles.inputError,
              ),
            ),
          _buildBottomTools(),
          const SizedBox(height: 6),
          Row(
            children: [
              SizedBox.square(
                dimension: _backButtonSize,
                child: IgnorePointer(
                  ignoring: _picking || _eventFlowOpen,
                  child: BackButton(
                    color: context.foregroundColor(_ink),
                    onPressed: _leavePage,
                  ),
                ),
              ),
              if (!widget.hideAddEvent || _saveFailed) ...[
                const SizedBox(width: _actionSpacing),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: FilledButton(
                      onPressed:
                          _eventFlowOpen ||
                              _picking ||
                              _loadingDraft ||
                              _pendingSaves > 0
                          ? null
                          : () async {
                              debugPrint('Add Event Button Clicked');

                              if (_saveFailed) {
                                await _saveDraft();
                              } else {
                                if (_cameraOpen) _closeCamera();
                                await _completeEvent();
                              }
                            },
                      style: FilledButton.styleFrom(
                        backgroundColor: context.appColors.buttonPrimary,
                        foregroundColor: context.appColors.buttonText,
                        shape: const RoundedRectangleBorder(
                          borderRadius: _actionBorderRadius,
                        ),
                      ),
                      child: Text(_saveFailed ? 'Retry' : 'Add Event'),
                    ),
                  ),
                ),
                const SizedBox(width: _backButtonSize + _actionSpacing),
              ],
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildTimeline() {
    if (_timeSlots.isEmpty) return const SizedBox.shrink();
    final enabled = _canEdit && !_saveFailed && _pendingSaves == 0;
    return LayoutBuilder(
      builder: (context, constraints) {
        final itemWidth = (constraints.maxWidth / 5).clamp(
          64.0,
          double.infinity,
        );
        if (!_timelinePositioned) {
          _timelinePositioned = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted || !_timelineScroll.hasClients) {
              _timelinePositioned = false;
              return;
            }
            final offset =
                (_selectedTime - 2).clamp(0, _timeSlots.length) * itemWidth;
            _timelineScroll.jumpTo(
              offset.clamp(0.0, _timelineScroll.position.maxScrollExtent),
            );
          });
        }
        return SizedBox(
          height: 40,
          child: ListView.builder(
            controller: _timelineScroll,
            scrollDirection: Axis.horizontal,
            itemCount: _timeSlots.length,
            itemExtent: itemWidth,
            itemBuilder: (context, index) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: Semantics(
                selected: index == _selectedTime,
                child: TextButton(
                  onPressed: enabled && index != _selectedTime
                      ? () {
                          if (_cameraOpen) _closeCamera();
                          _selectTime(index);
                        }
                      : null,
                  style: TextButton.styleFrom(
                    backgroundColor: index == _selectedTime
                        ? context.appColors.primary
                        : null,
                    foregroundColor: index == _selectedTime
                        ? context.appColors.primaryText
                        : context.appColors.textSecondary,
                    disabledForegroundColor: index == _selectedTime
                        ? context.appColors.primaryText
                        : context.mutedColor(_muted),
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    minimumSize: const Size(0, 30),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                      side:
                          (index == _selectedTime
                              ? _items.isNotEmpty
                              : _slotsWithData.contains(_timeSlots[index].id))
                          ? BorderSide(
                              color: index == _selectedTime
                                  ? context.appColors.primaryText
                                  : context.appColors.primary,
                              width: 2,
                            )
                          : BorderSide.none,
                    ),
                    textStyle: const TextStyle(fontSize: 11),
                  ),
                  child: Text(
                    _timeLabel(index),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildBottomTools() {
    return Container(
      decoration: BoxDecoration(
        color: context.surfaceColor(AppColors.surface),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: context.borderColor(_line)),
      ),
      child: Row(
        children: [
          Expanded(
            child: _tool(
              'PDF',
              const Icon(Icons.picture_as_pdf_outlined, size: 19),
              _canEdit
                  ? () {
                      if (_cameraOpen) _closeCamera();
                      _pickPdf();
                    }
                  : null,
            ),
          ),
          Expanded(
            child: _tool(
              'Photo',
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: _canEdit || _cameraOpen
                        ? context.foregroundColor(_ink)
                        : context.borderColor(_line),
                  ),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.circle,
                  size: 55,
                  color: _canEdit || _cameraOpen
                      ? context.foregroundColor(_ink)
                      : context.borderColor(_line),
                ),
              ),
              _cameraOpen
                  ? () => _cameraActions.capture?.call()
                  : _canEdit
                  ? widget.onCamera ?? _takePhoto
                  : null,
              tooltip: 'Take a photo',
            ),
          ),
          Expanded(
            child: InkWell(
              onTap: _canEdit
                  ? () {
                      if (_cameraOpen) _closeCamera();
                      _noteController.clear();
                      setState(() {
                        _selectedCard = -1;
                        _noteVoiceOpen = true;
                      });
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted && _noteVoiceOpen)
                          _noteFocus.requestFocus();
                      });
                    }
                  : null,
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.edit_note_outlined,
                      color: context.foregroundColor(_ink),
                      size: 21,
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Note & voice',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: context.foregroundColor(_ink),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tool(
    String label,
    Widget icon,
    VoidCallback? onPressed, {
    String? tooltip,
  }) {
    final button = TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: context.foregroundColor(_ink),
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 5),
        textStyle: const TextStyle(fontSize: 11),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [icon, const SizedBox(height: 3), Text(label)],
      ),
    );
    return tooltip == null ? button : Tooltip(message: tooltip, child: button);
  }

  Widget _buildEventItems() {
    return SizedBox(
      height: 82,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _items.length,
        separatorBuilder: (_, _) => const SizedBox(width: 9),
        itemBuilder: (context, index) {
          final item = _items[index];
          final selected = _selectedCard == index;
          final included = _selectedItemIds.contains(item.id);
          final notePreview = item.type == EventItemType.note
              ? item.text.trim()
              : '';

          final icon = switch (item.type) {
            EventItemType.note => Icons.sticky_note_2_outlined,
            EventItemType.pdf => Icons.picture_as_pdf_outlined,
            EventItemType.photo => Icons.image_outlined,
            EventItemType.audio => Icons.mic_none_rounded,
          };

          return InkWell(
            onTap: _canEdit
                ? () {
                    if (_cameraOpen) _closeCamera();
                    _selectItem(index);
                  }
                : null,
            borderRadius: BorderRadius.circular(12),
            child: AnimatedContainer(
              height: 82,
              duration: const Duration(milliseconds: 180),
              width: 82,
              padding: EdgeInsets.all(item.type == EventItemType.photo ? 2 : 7),
              decoration: BoxDecoration(
                color: context.surfaceColor(AppColors.cardBackground),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _attachmentInvalid
                      ? AppColors.error
                      : selected
                      ? context.appColors.primary
                      : context.borderColor(_line),
                  width: _attachmentInvalid
                      ? 2
                      : selected
                      ? 1.5
                      : 1,
                ),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  item.type == EventItemType.photo
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(9),
                          child: FutureBuilder<File>(
                            future: _store.file(_scope, item),
                            builder: (context, snapshot) {
                              final file = snapshot.data;
                              if (file == null) {
                                return Icon(
                                  icon,
                                  color: context.mutedColor(_muted),
                                  size: 25,
                                );
                              }
                              return Image.file(
                                file,
                                width: double.infinity,
                                height: double.infinity,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => Icon(
                                  icon,
                                  color: context.mutedColor(_muted),
                                  size: 25,
                                ),
                              );
                            },
                          ),
                        )
                      : notePreview.isNotEmpty
                      ? Padding(
                          padding: const EdgeInsets.only(top: 23),
                          child: Text(
                            notePreview,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: context.foregroundColor(_ink),
                              fontSize: 12,
                              height: 1.2,
                            ),
                          ),
                        )
                      : Icon(
                          icon,
                          color: selected
                              ? context.accentColor(_green)
                              : context.mutedColor(_muted),
                          size: 25,
                        ),
                  if (!widget.isPersonal)
                    Positioned(
                      top: 2,
                      right: 2,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: _canEdit
                            ? () => setState(() {
                                if (!_selectedItemIds.add(item.id)) {
                                  _selectedItemIds.remove(item.id);
                                }
                                _attachmentValidationAttempted = false;
                              })
                            : null,
                        child: Icon(
                          included
                              ? Icons.check_circle
                              : Icons.radio_button_unchecked,
                          color: included
                              ? context.accentColor(_green)
                              : _attachmentInvalid
                              ? AppColors.error
                              : context.mutedColor(AppColors.textSecondary),
                          size: 23,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildPreviewCard() {
    final item = _selectedItem!;
    final photo = item.type == EventItemType.photo;
    return LayoutBuilder(
      builder: (context, constraints) => ClipRect(
        child: Stack(
          fit: StackFit.expand,
          children: [
            _buildSelectedPreview(),
            Positioned(
              bottom: 6,
              left: 6,
              child: IconButton.filled(
                tooltip: 'Remove attachment',
                style: _previewIconStyle,
                onPressed: _canEdit && _pendingSaves == 0 && !_saveFailed
                    ? _removeSelectedItem
                    : null,
                icon: const Icon(Icons.close, size: 22),
              ),
            ),
            if (photo || item.type == EventItemType.pdf)
              Positioned(
                bottom: 6,
                left: 0,
                right: 0,
                child: Center(
                  child: IconButton.filled(
                    tooltip: photo ? 'Edit photo' : 'Edit PDF',
                    style: _previewIconStyle,
                    onPressed: _canEdit && _previewFile != null
                        ? (photo ? _editPhoto : _editPdf)
                        : null,
                    icon: const Icon(Icons.edit_outlined, size: 22),
                  ),
                ),
              ),
            if (photo)
              Positioned(
                bottom: 6,
                right: 6,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: constraints.maxWidth / 2,
                  ),
                  child: TextButton.icon(
                    style: _previewButtonStyle,
                    onPressed: _canEdit ? _editSelectedTag : null,
                    icon: const Icon(Icons.sell_outlined, size: 16),
                    label: Text(
                      item.tag.isEmpty ? 'Tag' : item.tag,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  ButtonStyle get _previewIconStyle => IconButton.styleFrom(
    minimumSize: const Size.square(44),
    fixedSize: const Size.square(44),
    visualDensity: VisualDensity.standard,
    padding: EdgeInsets.zero,
    tapTargetSize: MaterialTapTargetSize.padded,
    backgroundColor: context.surfaceColor(AppColors.surface),
    foregroundColor: context.foregroundColor(AppColors.textPrimary),
    disabledBackgroundColor: context.backgroundColor(_canvas),
    disabledForegroundColor: context.mutedColor(_muted),
  );

  ButtonStyle get _previewButtonStyle => TextButton.styleFrom(
    backgroundColor: context.surfaceColor(AppColors.surface),
    foregroundColor: context.foregroundColor(_ink),
    disabledBackgroundColor: context.backgroundColor(_canvas),
    disabledForegroundColor: context.mutedColor(_muted),
  );

  Future<void> _editSelectedTag() async {
    final item = _selectedItem;
    if (!_canEdit || item == null) return;
    final scope = _scope;
    FocusScope.of(context).unfocus();
    final userId = _userId;
    final tagKey = 'event_tags_$userId';
    var recentTags = <String>[];
    SharedPreferences? preferences;
    try {
      preferences = await SharedPreferences.getInstance();
      recentTags = preferences.getStringList(tagKey) ?? [];
      final records = await _store.records(userId: userId);
      for (final record in records) {
        final value = record.item.tag.trim();
        if (value.isNotEmpty &&
            !recentTags.any(
              (tag) => tag.toLowerCase() == value.toLowerCase(),
            )) {
          recentTags.add(value);
        }
      }
    } catch (_) {
      // Tag editing remains available if local history cannot be read.
    }
    if (!mounted || !_canEdit || scope != _scope) return;
    final controller = TextEditingController(text: item.tag);
    setState(() => _editingTag = true);
    String? tag;
    try {
      tag = await showDialog<String>(
        context: context,
        barrierColor: Colors.black26,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: context.surfaceColor(AppColors.surface),
          surfaceTintColor: AppColors.transparent,
          title: Text(
            item.tag.isEmpty ? 'Add tag' : 'Edit tag',
            style: TextStyle(
              color: context.foregroundColor(AppColors.textPrimary),
            ),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: controller,
                  autofocus: true,
                  textInputAction: TextInputAction.done,
                  cursorColor: context.appColors.primary,
                  style: TextStyle(
                    color: context.foregroundColor(AppColors.textPrimary),
                  ),
                  decoration: InputDecoration(
                    labelText: 'Tag',
                    hintText: 'Enter a tag',
                    hintStyle: TextStyle(
                      color: context.mutedColor(AppColors.hintText),
                    ),
                    labelStyle: TextStyle(
                      color: context.mutedColor(AppColors.textSecondary),
                    ),
                  ),
                  onSubmitted: (value) =>
                      Navigator.of(dialogContext).pop(value.trim()),
                ),
                if (recentTags.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(
                    'Recent tags',
                    style: TextStyle(
                      color: context.mutedColor(AppColors.textSecondary),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      for (final recent in recentTags)
                        ActionChip(
                          label: Text(recent),
                          onPressed: () {
                            controller.text = recent;
                            controller.selection = TextSelection.collapsed(
                              offset: recent.length,
                            );
                          },
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(
                'Cancel',
                style: TextStyle(
                  color: context.mutedColor(AppColors.textSecondary),
                ),
              ),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: context.appColors.buttonPrimary,
                foregroundColor: context.appColors.buttonText,
              ),
              onPressed: () =>
                  Navigator.of(dialogContext).pop(controller.text.trim()),
              child: const Text('Save'),
            ),
          ],
        ),
      );
    } finally {
      if (mounted) setState(() => _editingTag = false);
      // Wait for the closing dialog animation before disposing its controller.
      await Future<void>.delayed(const Duration(milliseconds: 300));
      controller.dispose();
    }
    if (!mounted || tag == null || !_canEdit || scope != _scope) return;
    final index = _items.indexWhere((entry) => entry.id == item.id);
    if (index < 0) return;
    setState(() => _items[index] = _items[index].withTag(tag!));
    final saved = await _saveDraft();
    if (saved && tag.isNotEmpty && preferences != null) {
      try {
        final updated = [
          tag,
          ...recentTags.where(
            (value) => value.toLowerCase() != tag!.toLowerCase(),
          ),
        ];
        await preferences.setStringList(tagKey, updated.take(20).toList());
      } catch (_) {
        // The tag itself is already saved in the draft.
      }
    }
  }

  Widget _buildSelectedPreview() {
    if (_draftError != null) return _buildSitePrompt();

    final file = _previewFile;
    if (file == null) {
      return Center(
        child: CircularProgressIndicator(
          color: context.accentColor(AppColors.primary),
        ),
      );
    }

    final item = _selectedItem!;
    return EventAttachmentPreview(
      key: ValueKey('${item.id}:$_previewVersion'),
      file: file,
      item: item,
      onEditPdf: _editPdf,
      fillPreview: item.type == EventItemType.pdf,
      fitPhotoWidth: true,
    );
  }

  Widget _buildNoteField() {
    return TextField(
      enabled: _canEdit,
      controller: _noteController,
      focusNode: _noteFocus,
      onChanged: _noteChanged,
      expands: true,
      minLines: null,
      maxLines: null,
      keyboardType: TextInputType.multiline,
      textAlignVertical: TextAlignVertical.top,
      cursorColor: context.appColors.primary,
      style: TextStyle(
        color: context.foregroundColor(_ink),
        fontSize: 14,
        height: 1.5,
      ),
      decoration: InputDecoration(
        hintText: 'Start typing...',
        hintStyle: TextStyle(color: context.mutedColor(AppColors.hintText)),
        filled: true,
        fillColor: context.surfaceColor(AppColors.inputBackground),
        border: OutlineInputBorder(),
        enabledBorder: OutlineInputBorder(
          borderSide: BorderSide(
            color: context.borderColor(AppColors.inputBorder),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: BorderSide(color: context.accentColor(_green)),
        ),
        contentPadding: EdgeInsets.all(8),
      ),
    );
  }

  Widget _buildDeleteNoteButton() {
    return IconButton(
      tooltip: 'Delete note',
      onPressed: _canEdit && _pendingSaves == 0 && !_saveFailed
          ? _removeSelectedItem
          : null,
      icon: const Icon(Icons.delete_outline),
    );
  }
}
