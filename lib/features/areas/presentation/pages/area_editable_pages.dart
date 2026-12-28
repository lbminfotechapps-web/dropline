import 'package:dropline/core/theme/appcolors.dart';
import 'package:dropline/core/theme/app_theme.dart';
import 'package:dropline/core/router/app_router.dart';
import 'package:dropline/core/router/bottom_navigation.dart';
import 'package:dropline/core/di/global_di.dart';
import 'package:dropline/features/event/domain/entities/event_area.dart';
import 'package:dropline/features/event/domain/usecases/load_event_options.dart';
import 'package:dropline/core/utility/widgets/appbar.dart';
import 'package:dropline/features/areas/presentation/bloc/areabloc.dart';
import 'package:dropline/features/areas/presentation/bloc/areaevent.dart';
import 'package:dropline/features/areas/presentation/bloc/areastate.dart';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:shared_preferences/shared_preferences.dart';

class AreaEditablePage extends StatefulWidget {
  const AreaEditablePage({
    super.key,
    required this.loginUserId,
    required this.projectId,
    this.projectName = 'Laxmi Gauri',
    this.labels = const ['Building', 'Level', 'Apartment', 'Room'],
    this.aboutAreas = '',
  });

  final String loginUserId;
  final String projectId;
  final String projectName;
  final List<String> labels;
  final String aboutAreas;

  @override
  State<AreaEditablePage> createState() => _AreaEditablePageState();
}

class _AreaNode {
  _AreaNode(this.name, [List<_AreaNode>? children, this.id, this.hierarchyKey])
    : children = children ?? [];

  String name;
  String? id;
  String? hierarchyKey;
  final List<_AreaNode> children;

  Map<String, dynamic> toJson() => {
    'name': name,
    if (id != null) 'id': id,
    if (hierarchyKey != null) 'hierarchyKey': hierarchyKey,
    'children': children.map((node) => node.toJson()).toList(),
  };

  factory _AreaNode.fromJson(Map<String, dynamic> json) => _AreaNode(
    (json['name'] ?? '').toString(),
    ((json['children'] as List?) ?? [])
        .map(
          (item) => _AreaNode.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList(),
    json['id']?.toString(),
    json['hierarchyKey']?.toString(),
  );
}

class _AreaEditablePageState extends State<AreaEditablePage> {
  static const _bg = Color(0xFF092A3B);
  static const _surface = Color(0xFF123448);
  static const _border = Color(0xFF31576B);
  static const _muted = Color(0xFF9FC1D5);
  static const _white = Color(0xFFF0F4FC);
  static const _primaryAccent = AppColors.primary;
  static const _levelNames = [
    'Main area',
    'Sub-area',
    'Smaller area',
    'Smallest area',
  ];
  bool _submitting = false;
  final List<_AreaNode> _roots = [];
  final List<_AreaNode?> _selected = List<_AreaNode?>.filled(4, null);
  final _input = TextEditingController();
  final _inputFocus = FocusNode();
  final _editName = TextEditingController();
  final _editFocus = FocusNode();
  _AreaNode? _editingEntry;
  String? _editError;
  final _scroll = ScrollController();

  late final List<String> _labels;
  late final String _storageKey;
  String _about = '';
  String? _error;
  String? _notice;
  int _step = 0;
  bool _loading = true;
  Future<void> _pendingSave = Future<void>.value();
  String? _originalDraft;
  String _originalRoots = '[]';
  WorkspaceExitScope? _workspaceScope;
  late final Future<bool> Function(int) _workspaceHandler = _requestWorkspace;
  int _exitDestination = 1;
  bool _promptingExit = false;
  bool _updating = false;
  _AreaNode? _updatingEntry;
  bool _deleting = false;
  _AreaNode? _deletingEntry;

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
  void initState() {
    super.initState();
    const defaults = ['Building', 'Level', 'Apartment', 'Room'];
    _labels = List.generate(4, (i) {
      final value = i < widget.labels.length ? widget.labels[i].trim() : '';
      return value.isEmpty ? defaults[i] : value;
    });
    _about = widget.aboutAreas;
    _storageKey =
        'area_setup_v2_${widget.projectId.isEmpty ? widget.projectName : widget.projectId}';
    _load();
  }

  Map<String, dynamic> _buildAreaDetails() {
    return {
      'buildings': _roots.map((building) {
        return {
          'building_name': building.name,
          'levels': building.children.map((level) {
            return {
              'level_name': level.name,
              'apartments': level.children.map((apartment) {
                return {
                  'apartment_name': apartment.name,
                  'rooms': apartment.children.map((room) => room.name).toList(),
                };
              }).toList(),
            };
          }).toList(),
        };
      }).toList(),
    };
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_storageKey);
      _originalDraft = saved;
      if (saved != null) {
        final data = Map<String, dynamic>.from(jsonDecode(saved) as Map);
        final roots = ((data['roots'] as List?) ?? [])
            .map((e) => _AreaNode.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
        if (!mounted) return;
        _roots.addAll(roots);
        _about = (data['aboutAreas'] ?? _about).toString();
      }
    } catch (e) {
      // A corrupt local draft must not prevent creating a fresh hierarchy.
      _notice = 'Unable to restore the saved draft.';
    }
    try {
      final areas = await sl<LoadEventOptions>().areas(
        widget.loginUserId,
        widget.projectId,
      );
      if (!mounted) return;
      _mergeServerAreas(areas);
    } catch (_) {
      _notice = 'Unable to refresh areas from the server.';
    }
    if (mounted) {
      _originalRoots = jsonEncode(_roots.map((node) => node.toJson()).toList());
      setState(() => _loading = false);
      _focusEmptyLevel();
    }
  }

  void _mergeServerAreas(List<EventArea> areas) {
    void merge(List<_AreaNode> nodes, String? parentKey) {
      for (final area in areas.where((area) => area.parentId == parentKey)) {
        _AreaNode? node;
        for (final candidate in nodes) {
          if (candidate.hierarchyKey == area.key ||
              (candidate.id == null &&
                  candidate.name.trim().toLowerCase() ==
                      area.name.trim().toLowerCase())) {
            node = candidate;
            break;
          }
        }
        if (node == null) {
          node = _AreaNode(area.name);
          nodes.add(node);
        } else if (node.hierarchyKey == area.key) {
          node.name = area.name;
        }
        node.id = area.id;
        node.hierarchyKey = area.key;
        merge(node.children, area.key);
      }
    }

    merge(_roots, null);
  }

  void _focusEmptyLevel() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_loading && _items(_step).isEmpty) {
        _inputFocus.requestFocus();
      }
    });
  }

  List<_AreaNode> _items(int step) =>
      step == 0 ? _roots : (_selected[step - 1]?.children ?? []);

  List<String> get _path {
    final path = <String>[];
    for (final node in _selected) {
      if (node == null) break;
      path.add(node.name);
    }
    return path;
  }

  Map<String, dynamic> _snapshot() => {
    'projectId': widget.projectId,
    'projectName': widget.projectName,
    'labels': _labels,
    'aboutAreas': _about,
    'roots': _roots.map((e) => e.toJson()).toList(),
    'selectedPath': _path,
    'step': _step,
  };

  Future<void> _save() {
    // Serialize writes so a slow earlier write cannot overwrite a newer one.
    final encoded = jsonEncode(_snapshot());
    _pendingSave = _pendingSave.catchError((_) {}).then((_) async {
      final prefs = await SharedPreferences.getInstance();
      if (!await prefs.setString(_storageKey, encoded)) {
        throw StateError('Could not save area setup');
      }
    });
    return _pendingSave;
  }

  void _reorderEntries(int oldIndex, int newIndex) {
    if (oldIndex == newIndex) return;
    setState(() {
      final entries = _items(_step);
      final entry = entries.removeAt(oldIndex);
      entries.insert(newIndex, entry);
    });
    _save();
  }

  void _clearEntry() {
    _cancelEntryEdit();
    _input.clear();
    _error = null;
    _notice = null;
  }

  void _choose(_AreaNode node) {
    if (!_saveEntryEdit()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _selected[_step] = node;
      for (int i = _step + 1; i < 4; i++) {
        _selected[i] = null;
      }
      if (_step < 3) _step++;
      _clearEntry();
    });
    _scrollToTop();
    _focusEmptyLevel();
    _save();
  }

  void _scrollToTop() {
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _addNames({bool refocus = true}) {
    final names = _input.text
        .split(RegExp(r'[,\r\n]+'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    if (names.isEmpty) {
      setState(() => _error = 'Enter at least one name.');
      return;
    }
    final items = _items(_step);
    final existing = items.map((e) => e.name.toLowerCase()).toSet();
    final added = <_AreaNode>[];
    for (final name in names) {
      if (existing.add(name.toLowerCase())) added.add(_AreaNode(name));
    }
    if (added.isEmpty) {
      setState(() => _error = 'These names already exist.');
      return;
    }
    setState(() {
      items.addAll(added);
      _input.clear();
      _error = null;
      _notice = null;
    });
    if (refocus) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_submitting) {
          _inputFocus.requestFocus();
          SystemChannels.textInput.invokeMethod<void>('TextInput.show');
        }
      });
    }
    _save();
  }

  void _cancelEntryEdit() {
    _editingEntry = null;
    _editError = null;
    _editName.clear();
  }

  String? _nameError(_AreaNode node, String name) {
    if (name.isEmpty) return 'Enter a name.';
    final taken = _items(_step).any(
      (entry) =>
          !identical(entry, node) &&
          entry.name.toLowerCase() == name.toLowerCase(),
    );
    return taken ? 'That name already exists.' : null;
  }

  bool _saveEntryEdit() {
    final entry = _editingEntry;
    if (entry == null) return true;
    final name = _editName.text.trim();
    final error = _nameError(entry, name);
    if (error != null) {
      setState(() => _editError = error);
      return false;
    }
    if (name == entry.name) {
      setState(_cancelEntryEdit);
      return true;
    }
    if (entry.id != null && entry.id!.isNotEmpty) {
      if (_updating) return false;
      final idKeys = ['building_id', 'level_id', 'apprtment_id', 'room_id'];
      final nameKeys = [
        'building_name',
        'level_name',
        'apprtment_name',
        'room_name',
      ];
      final payload = <String, dynamic>{
        'login_user_id': widget.loginUserId,
        idKeys[_step]: entry.id,
        nameKeys[_step]: name,
      };
      final Areaevent event;
      switch (_step) {
        case 0:
          event = UpdateMainAreaEvent(jsonData: payload);
          break;
        case 1:
          event = UpdateSubAreaEvent(jsonData: payload);
          break;
        case 2:
          event = UpdateSmallerAreaEvent(jsonData: payload);
          break;
        default:
          event = UpdateSmallestAreaEvent(jsonData: payload);
      }
      setState(() {
        _updating = true;
        _updatingEntry = entry;
      });
      context.read<Areabloc>().add(event);
      return false;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      entry.name = name;
      _cancelEntryEdit();
    });
    _save();
    return true;
  }

  void _editItem(_AreaNode node) {
    if (identical(node, _editingEntry) || !_saveEntryEdit()) return;
    _inputFocus.unfocus();
    setState(() {
      _editingEntry = node;
      _editError = null;
      _editName.text = node.name;
      _editName.selection = TextSelection(
        baseOffset: 0,
        extentOffset: node.name.length,
      );
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !identical(_editingEntry, node)) return;
      _editFocus.requestFocus();
      SystemChannels.textInput.invokeMethod<void>('TextInput.show');
    });
  }

  void _acceptSavedRename(_AreaNode node, String name) {
    final path = [
      for (var i = 0; i < _step; i++) _selected[i]!.name,
      node.name,
    ];
    void renameIn(List<dynamic> roots) {
      var siblings = roots;
      for (var depth = 0; depth < path.length; depth++) {
        final index = siblings.indexWhere(
          (item) =>
              item is Map &&
              ((depth == path.length - 1 &&
                      node.hierarchyKey != null &&
                      item['hierarchyKey'] == node.hierarchyKey) ||
                  item['name']?.toString().trim().toLowerCase() ==
                      path[depth].trim().toLowerCase()),
        );
        if (index < 0) return;
        final item = siblings[index] as Map;
        if (depth == path.length - 1) {
          item['name'] = name;
          return;
        }
        final children = item['children'];
        if (children is! List) return;
        siblings = children;
      }
    }

    final originalRoots = jsonDecode(_originalRoots) as List;
    renameIn(originalRoots);
    _originalRoots = jsonEncode(originalRoots);
    if (_originalDraft != null) {
      try {
        final original = jsonDecode(_originalDraft!) as Map<String, dynamic>;
        if (original['roots'] is List) renameIn(original['roots'] as List);
        _originalDraft = jsonEncode(original);
      } catch (_) {
        // The restored draft may have been unreadable at startup.
      }
    }
    node.name = name;
  }

  Future<void> _refreshUpdatedArea() async {
    final entry = _updatingEntry;
    if (entry == null) return;
    final submittedName = _editName.text.trim();
    _acceptSavedRename(entry, submittedName);
    try {
      final areas = await sl<LoadEventOptions>().areas(
        widget.loginUserId,
        widget.projectId,
      );
      final matches = areas.where((area) => area.key == entry.hierarchyKey);
      if (matches.isEmpty) throw StateError('Updated area not found');
      final byKey = {for (final area in areas) area.key: area};
      for (final sibling in _items(_step)) {
        final refreshed = byKey[sibling.hierarchyKey];
        if (refreshed != null && sibling.name != refreshed.name) {
          _acceptSavedRename(sibling, refreshed.name);
        }
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Area updated, but could not refresh it.'),
          ),
        );
      }
    }
    try {
      await _save();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Area updated, but could not save the local draft.'),
          ),
        );
      }
    }
    if (!mounted) return;
    setState(() {
      _updating = false;
      _updatingEntry = null;
      _cancelEntryEdit();
    });
  }

  Future<void> _deleteItem(_AreaNode node) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: context.surfaceColor(_surface),
        title: Text(
          'Delete area?',
          style: TextStyle(color: context.foregroundColor(_white)),
        ),
        content: Text(
          'Delete "${node.name}" and all its nested areas permanently?',
          style: TextStyle(color: context.mutedColor(_muted)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );
    if (!mounted || ok != true) return;
    if (node.id != null && node.id!.isNotEmpty) {
      final idKeys = ['building_id', 'level_id', 'apprtment_id', 'room_id'];
      final payload = <String, dynamic>{
        'login_user_id': widget.loginUserId,
        idKeys[_step]: node.id,
      };
      final Areaevent event;
      switch (_step) {
        case 0:
          event = DeleteMainAreaEvent(jsonData: payload);
          break;
        case 1:
          event = DeleteSubAreaEvent(jsonData: payload);
          break;
        case 2:
          event = DeleteSmallerAreaEvent(jsonData: payload);
          break;
        default:
          event = DeleteSmallestAreaEvent(jsonData: payload);
      }
      setState(() {
        _deleting = true;
        _deletingEntry = node;
      });
      context.read<Areabloc>().add(event);
      return;
    }
    _removeEntry(node);
    _save();
  }

  void _removeEntry(_AreaNode node) {
    setState(() {
      _items(_step).remove(node);
      if (identical(_editingEntry, node)) _cancelEntryEdit();
      if (identical(_selected[_step], node)) {
        for (var i = _step; i < 4; i++) _selected[i] = null;
      }
    });
    _focusEmptyLevel();
  }

  Future<void> _finishDelete() async {
    final node = _deletingEntry;
    if (node == null) return;
    final names = [
      for (var i = 0; i < _step; i++) _selected[i]!.name,
      node.name,
    ];
    void removeFrom(List<dynamic> roots) {
      var siblings = roots;
      for (var depth = 0; depth < names.length; depth++) {
        final index = siblings.indexWhere(
          (item) =>
              item is Map &&
              ((depth == names.length - 1 &&
                      node.hierarchyKey != null &&
                      item['hierarchyKey'] == node.hierarchyKey) ||
                  (item['name']?.toString().trim().toLowerCase() ==
                      names[depth].trim().toLowerCase())),
        );
        if (index < 0) return;
        if (depth == names.length - 1) {
          siblings.removeAt(index);
          return;
        }
        final children = (siblings[index] as Map)['children'];
        if (children is! List) return;
        siblings = children;
      }
    }

    try {
      final originalRoots = jsonDecode(_originalRoots) as List;
      removeFrom(originalRoots);
      _originalRoots = jsonEncode(originalRoots);
      if (_originalDraft != null) {
        final original = jsonDecode(_originalDraft!) as Map<String, dynamic>;
        if (original['roots'] is List) removeFrom(original['roots'] as List);
        _originalDraft = jsonEncode(original);
      }
    } catch (_) {
      // Keep the existing draft if it cannot be decoded.
    }
    _removeEntry(node);
    try {
      final areas = await sl<LoadEventOptions>().areas(
        widget.loginUserId,
        widget.projectId,
      );
      if (!mounted) return;
      final byKey = {for (final area in areas) area.key: area};
      for (final sibling in _items(_step)) {
        final refreshed = byKey[sibling.hierarchyKey];
        if (refreshed != null && sibling.name != refreshed.name) {
          _acceptSavedRename(sibling, refreshed.name);
        }
      }
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Area deleted, but could not refresh the list.'),
          ),
        );
    }
    try {
      await _save();
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Area deleted, but could not save the local draft.'),
          ),
        );
    }
    if (!mounted) return;
    setState(() {
      _deleting = false;
      _deletingEntry = null;
    });
  }

  Future<void> _finish() async {
    if (_loading || _submitting) return;

    // Save an item that is currently being edited.
    if (!_saveEntryEdit()) return;

    // Add any names typed into the input but not yet added.
    if (_input.text.trim().isNotEmpty) {
      _addNames(refocus: false);

      // _addNames leaves the input unchanged if validation fails.
      if (_input.text.trim().isNotEmpty) return;
    }

    if (_roots.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Please add at least one ${_labels[0]}.')),
      );
      return;
    }

    if (widget.loginUserId.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Login user ID not found. Please log in again.'),
        ),
      );
      return;
    }

    if (widget.projectId.trim().isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Project ID not found.')));
      return;
    }

    FocusScope.of(context).unfocus();

    // Set this before awaiting to prevent multiple submissions.
    setState(() {
      _submitting = true;
    });

    try {
      // Keep the latest hierarchy as a local draft as well.
      await _save();

      if (!mounted) return;

      final requestData = <String, dynamic>{
        'login_user_id': widget.loginUserId,
        'project_id': widget.projectId,

        'main_area': _labels[0],
        'sub_area': _labels[1],
        'smaller_area': _labels[2],
        'smallest_area': _labels[3],
        'area_det_arr': _buildAreaDetails(),
      };

      debugPrint('[Area Save & Exit] Request: ${jsonEncode(requestData)}');

      context.read<Areabloc>().add(StoreAreaEvent(jsonData: requestData));
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _submitting = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not prepare the area data: $error')),
      );
    }
  }

  Future<bool> _requestWorkspace([int destination = 1]) async {
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return true;
    if (_loading || _submitting || _updating || _deleting || _promptingExit)
      return false;
    _exitDestination = destination;
    final changed =
        jsonEncode(_roots.map((node) => node.toJson()).toList()) !=
            _originalRoots ||
        _input.text.trim().isNotEmpty ||
        (_editingEntry != null && _editName.text.trim() != _editingEntry!.name);
    if (!changed) {
      _returnToWorkspace();
      return false;
    }
    _promptingExit = true;
    final saveChanges = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Save changes?'),
        content: const Text('Do you want to save your area changes?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('No'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Yes'),
          ),
        ],
      ),
    );
    _promptingExit = false;
    if (!mounted || saveChanges == null) return false;
    if (saveChanges) {
      await _finish();
      return false;
    }
    try {
      await _pendingSave.catchError((_) {});
      final preferences = await SharedPreferences.getInstance();
      final restored = _originalDraft == null
          ? await preferences.remove(_storageKey)
          : await preferences.setString(_storageKey, _originalDraft!);
      if (!restored) throw StateError('Could not restore area draft');
      if (mounted) _returnToWorkspace();
      return false;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not discard changes. Please try again.'),
          ),
        );
      }
      return false;
    }
  }

  void _returnToWorkspace() {
    final workspace = _workspaceScope;
    if (workspace == null) {
      context.go(AppRouter.me);
      return;
    }
    // These pages were pushed on the branch Navigator, so changing the
    // GoRouter location alone does not remove them from its imperative stack.
    Navigator.of(context).popUntil((route) => route.isFirst);
    workspace.goToDestination(_exitDestination);
  }

  void _goBack() {
    if (_loading || _submitting || _updating || _deleting || _promptingExit)
      return;
    if (_step == 0) {
      _requestWorkspace();
      return;
    }
    if (!_saveEntryEdit()) return;
    if (_input.text.trim().isNotEmpty) {
      _addNames(refocus: false);
      if (_input.text.trim().isNotEmpty) return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _step--;
      for (var i = _step; i < _selected.length; i++) {
        _selected[i] = null;
      }
      _clearEntry();
    });
    _scrollToTop();
    _save();
  }

  @override
  void dispose() {
    _workspaceScope?.controller.unregister(_workspaceHandler);
    _input.dispose();
    _inputFocus.dispose();
    _editName.dispose();
    _editFocus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  InputDecoration _decoration(String hint) => InputDecoration(
    hintText: hint,
    hintStyle: TextStyle(color: context.mutedColor(_muted), fontSize: 15),
    filled: true,
    fillColor: context.surfaceColor(_surface),
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    enabledBorder: OutlineInputBorder(
      borderSide: BorderSide(color: context.borderColor(_border)),
      borderRadius: BorderRadius.circular(12),
    ),
    focusedBorder: OutlineInputBorder(
      borderSide: BorderSide(
        color: context.accentColor(_primaryAccent),
        width: 1.5,
      ),
      borderRadius: BorderRadius.circular(12),
    ),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
  );

  Widget _addButton(
    VoidCallback callback, {
    double width = 74,
    double? height,
  }) => SizedBox(
    width: width,
    height: height,
    child: FilledButton(
      onPressed: callback,
      style: FilledButton.styleFrom(
        backgroundColor: context.accentColor(_primaryAccent),
        foregroundColor: WhiteAppTheme.isEnabled(context)
            ? Colors.white
            : AppColors.primaryText,
        padding: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: const Text(
        'Add',
        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
      ),
    ),
  );

  Widget _entryTile(_AreaNode node) => InkWell(
    onTap: _step < 3 ? () => _choose(node) : null,
    onLongPress: () => _showItemActions(node),
    borderRadius: BorderRadius.circular(12),
    child: Container(
      constraints: const BoxConstraints(minHeight: 48),
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: context.surfaceColor(_surface),
        border: Border.all(color: context.borderColor(_border)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              node.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: context.foregroundColor(_white),
                fontSize: 14,
              ),
            ),
          ),
          if (_step < 3)
            Icon(Icons.chevron_right, color: context.foregroundColor(_white)),
        ],
      ),
    ),
  );

  Future<void> _showItemActions(_AreaNode node) async {
    FocusScope.of(context).unfocus();
    final route = ModalBottomSheetRoute<String>(
      isScrollControlled: false,
      backgroundColor: context.surfaceColor(_surface),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ListTile(
            //   leading: Icon(Icons.edit, color: context.foregroundColor(_white)),
            //   title: Text(
            //     'Rename',
            //     style: TextStyle(color: context.foregroundColor(_white)),
            //   ),
            //   onTap: () {
            //     Navigator.pop(sheetContext, 'rename');
            //   },
            // ),
            ListTile(
              leading: const Icon(
                Icons.delete_outline,
                color: Colors.redAccent,
              ),
              title: const Text(
                'Delete',
                style: TextStyle(color: Colors.redAccent),
              ),
              onTap: () {
                Navigator.pop(sheetContext, 'delete');
              },
            ),
          ],
        ),
      ),
    );
    final action = await Navigator.of(context).push(route);
    await route.completed;
    if (!mounted) return;
    if (action == 'rename') {
      _editItem(node);
    } else if (action == 'delete') {
      _deleteItem(node);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<Areabloc, Areastate>(
      listener: (context, state) {
        if (_deleting) {
          if (state.status == Areastatus.success) {
            _finishDelete();
          } else if (state.status == Areastatus.failure) {
            setState(() {
              _deleting = false;
              _deletingEntry = null;
            });
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.errorMessage ?? 'Failed to delete area.'),
              ),
            );
          }
          return;
        }
        if (_updating) {
          if (state.status == Areastatus.success) {
            _refreshUpdatedArea();
          } else if (state.status == Areastatus.failure) {
            setState(() {
              _updating = false;
              _updatingEntry = null;
            });
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.errorMessage ?? 'Failed to update area.'),
              ),
            );
          }
          return;
        }
        if (!_submitting) return;
        if (state.status == Areastatus.success) {
          setState(() {
            _submitting = false;
          });

          _returnToWorkspace();
        } else if (state.status == Areastatus.failure) {
          setState(() {
            _submitting = false;
          });

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                state.errorMessage ?? 'Failed to save area. Please try again.',
              ),
            ),
          );
        }
      },
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop) _goBack();
        },
        child: Scaffold(
          backgroundColor: context.backgroundColor(_bg),
          appBar: CustomAppBar(
            title: 'Areas',
            subtitle: widget.projectName,
            onBackPressed: _goBack,
            actions: [
              TextButton(
                onPressed: _loading || _submitting || _updating || _deleting
                    ? null
                    : () {
                        _exitDestination = 1;
                        _finish();
                      },
                child: _submitting
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: context.accentColor(_primaryAccent),
                        ),
                      )
                    : Text(
                        'Save & Exit',
                        style: TextStyle(
                          color: context.accentColor(_primaryAccent),
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              ),
            ],
          ),
          body: AbsorbPointer(
            absorbing: _submitting || _updating || _deleting,
            child: SafeArea(
              child: _loading
                  ? Center(
                      child: CircularProgressIndicator(
                        color: context.accentColor(_primaryAccent),
                      ),
                    )
                  : Column(
                      children: [
                        Expanded(
                          child: ReorderableListView.builder(
                            scrollController: _scroll,
                            padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
                            buildDefaultDragHandles: false,
                            itemCount: _items(_step).length,
                            onReorderItem: _reorderEntries,
                            proxyDecorator: (child, index, animation) =>
                                Material(
                                  type: MaterialType.transparency,
                                  child: child,
                                ),
                            itemBuilder: (context, index) {
                              final entries = _items(_step);
                              final entry = entries[index];
                              return Padding(
                                key: ObjectKey(entry),
                                padding: const EdgeInsets.only(bottom: 8),
                                child: ReorderableDelayedDragStartListener(
                                  index: index,
                                  enabled:
                                      entries.length > 1 &&
                                      !identical(_editingEntry, entry),
                                  child: Row(
                                    children: [
                                      if (entries.length > 1)
                                        ReorderableDragStartListener(
                                          index: index,
                                          child: Padding(
                                            padding: const EdgeInsets.all(12),
                                            child: Icon(
                                              Icons.drag_indicator,
                                              color: context.mutedColor(_muted),
                                            ),
                                          ),
                                        ),
                                      if (identical(_editingEntry, entry)) ...[
                                        Expanded(
                                          child: TextField(
                                            controller: _editName,
                                            focusNode: _editFocus,
                                            textInputAction:
                                                TextInputAction.done,
                                            onSubmitted: (_) =>
                                                _saveEntryEdit(),
                                            style: TextStyle(
                                              color: context.foregroundColor(
                                                _white,
                                              ),
                                            ),
                                            decoration: _decoration(
                                              'Name',
                                            ).copyWith(errorText: _editError),
                                          ),
                                        ),
                                        TextButton(
                                          onPressed: _saveEntryEdit,
                                          style: TextButton.styleFrom(
                                            foregroundColor: context
                                                .accentColor(_primaryAccent),
                                          ),
                                          child: const Text('Save'),
                                        ),
                                        IconButton(
                                          tooltip: 'Cancel edit',
                                          color: context.foregroundColor(
                                            _white,
                                          ),
                                          onPressed: () =>
                                              setState(_cancelEntryEdit),
                                          icon: const Icon(Icons.close),
                                        ),
                                      ] else ...[
                                        Expanded(child: _entryTile(entry)),
                                        TextButton(
                                          onPressed: () => _editItem(entry),
                                          style: TextButton.styleFrom(
                                            foregroundColor: context
                                                .accentColor(_primaryAccent),
                                          ),
                                          child: const Text('Edit'),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              );
                            },
                            header: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (_step > 0) ...[
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: context.surfaceColor(_surface),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        for (var i = 0; i < _step; i++)
                                          Padding(
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 2,
                                            ),
                                            child: RichText(
                                              text: TextSpan(
                                                style: TextStyle(
                                                  color: context.mutedColor(
                                                    _muted,
                                                  ),
                                                  fontSize: 14,
                                                ),
                                                children: [
                                                  TextSpan(
                                                    text: '${_levelNames[i]}: ',
                                                  ),
                                                  TextSpan(
                                                    text:
                                                        _selected[i]?.name ??
                                                        '',
                                                    style: TextStyle(
                                                      color: context
                                                          .foregroundColor(
                                                            _white,
                                                          ),
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 22),
                                ],
                                Text.rich(
                                  TextSpan(
                                    text: '${_levelNames[_step]}: ',
                                    children: [
                                      TextSpan(
                                        text: _labels[_step],
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                  style: TextStyle(
                                    color: context.foregroundColor(_white),
                                    fontSize: 18,
                                    fontWeight: FontWeight.normal,
                                  ),
                                ),
                                const SizedBox(height: 9),
                                IntrinsicHeight(
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Expanded(
                                        child: TextField(
                                          controller: _input,
                                          focusNode: _inputFocus,
                                          minLines: 2,
                                          maxLines: 5,
                                          keyboardType: TextInputType.multiline,
                                          textInputAction:
                                              TextInputAction.newline,
                                          textCapitalization:
                                              TextCapitalization.words,
                                          style: TextStyle(
                                            color: context.foregroundColor(
                                              _white,
                                            ),
                                          ),
                                          decoration: _decoration(
                                            _step == 0
                                                ? 'e.g. ${_labels[0]} A, ${_labels[0]} B'
                                                : _step == 1
                                                ? 'e.g. Ground, First, Roof, Parking'
                                                : _step == 2
                                                ? 'e.g. Apt A, Penthouse, East Corridor'
                                                : 'e.g. Kitchen, Bedroom, Bathroom',
                                          ),
                                          onChanged: (_) {
                                            if (_error != null)
                                              setState(() => _error = null);
                                          },
                                        ),
                                      ),
                                      const SizedBox(width: 7),
                                      _addButton(() => _addNames()),
                                    ],
                                  ),
                                ),

                                if (_error != null)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 6),
                                    child: Text(
                                      _error!,
                                      style: const TextStyle(
                                        color: Colors.redAccent,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                if (_notice != null)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 7),
                                    child: Text(
                                      _notice!,
                                      style: TextStyle(
                                        color: context.mutedColor(_muted),
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                const SizedBox(height: 22),
                              ],
                            ),
                            footer: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // if (_items(_step).isEmpty)
                                //   Text(
                                //     'No entries yet. Add names above to get started.',
                                //     style: TextStyle(
                                //       color: context.mutedColor(_muted),
                                //       fontSize: 13,
                                //     ),
                                //   ),
                                if (_items(_step).isNotEmpty) ...[
                                  const SizedBox(height: 24),
                                  Text(
                                    _step < 3
                                        ? 'Tap an entry to continue. \n Long-press an entry to delete.'
                                        : 'Long-press an entry to delete.',
                                    style: TextStyle(
                                      color: context.mutedColor(_muted),
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
