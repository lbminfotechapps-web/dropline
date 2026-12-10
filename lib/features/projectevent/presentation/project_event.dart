import '../domain/entities/submit_event_data_entity.dart';
import 'package:dropline/core/theme/appcolors.dart';
import 'package:dropline/core/theme/app_theme.dart';
import 'package:dropline/core/utility/widgets/appbar.dart';
import 'package:dropline/features/projectevent/presentation/bloc/project_event_bloc.dart';
import 'package:dropline/features/projectevent/presentation/bloc/project_event_event.dart';
import 'package:dropline/features/projectevent/presentation/bloc/project_event_state.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_bloc/flutter_bloc.dart';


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
  int selected = 0;
  int? editing;
  bool newCategory = false, loading = true, closing = false, loadFailed = false;
  bool isCategorySubmitting = false;
  String? _selectAfterRefresh;
  List<_EventCategory> _cachedCategories = [];
  Future<void> pendingSave = Future.value();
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
  void dispose() {
    addText.dispose();
    editText.dispose();
    categoryText.dispose();
    super.dispose();
  }

  void error(String message) {
    if (mounted)
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> load() async {
    if (!mounted) return;
    setState(() { loading = true; loadFailed = false; });
    if (widget.loginUserId.trim().isEmpty || widget.projectId.trim().isEmpty) {
      setState(() { loading = false; loadFailed = true; });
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
      final stored = raw == null ? <_EventCategory>[] : (jsonDecode(raw) as List).map(_EventCategory.fromJson).toList();
      _cachedCategories = [...categories, ...stored.where((old) => !categories.any((c) =>
        old.id.isNotEmpty ? c.id == old.id : c.name.trim().toLowerCase() == old.name.trim().toLowerCase()))];
    } catch (_) {
      _cachedCategories = List<_EventCategory>.of(categories);
      error('Unable to read locally saved events.');
    }
    if (!mounted) return;
    context.read<ProjectEventBloc>().add(GetEventCategoryEvent(
      loginUserId: widget.loginUserId,
      projectId: widget.projectId,
    ));
  }

  String _localSnapshot() {
    final inactive = _cachedCategories.where((old) => !categories.any((c) =>
      old.id.isNotEmpty ? c.id == old.id : c.name.trim().toLowerCase() == old.name.trim().toLowerCase()));
    return jsonEncode([...categories, ...inactive].map((c) => c.toJson()).toList());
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
  bool addEvents({bool optional = false}) {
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
    FocusManager.instance.primaryFocus?.unfocus();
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
  }

  void createCategory() {
    if (isCategorySubmitting || loading || closing || loadFailed) return;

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

    bloc.add(SubmitEventCategoryEvent(
      loginUserId: widget.loginUserId,
      projectId: widget.projectId,
      eventCategoryName: name,
    ));
  }

  void projectEventListener(BuildContext context, ProjectEventState state) {
    if (!mounted) return;

    if (state is SubmitEventDataLoading) {
      setState(() => closing = true);
    } else if (state is SubmitEventDataSuccess) {
      _finishSubmission(state.response.message);
    } else if (state is SubmitEventDataError) {
      setState(() => closing = false);
      error(state.message);
    } else if (state is GetEventCategoryLoading) {
      setState(() { loading = true; loadFailed = false; });
    } else if (state is GetEventCategorySuccess) {
      final previousId = current?.id;
      final desiredName = _selectAfterRefresh;
      final byId = {for (final c in _cachedCategories) if (c.id.isNotEmpty) c.id: c.events};
      final legacyByName = {for (final c in _cachedCategories) if (c.id.isEmpty) c.name.trim().toLowerCase(): c.events};
      final updated = state.response.result.map((item) => _EventCategory(
        item.eventCategoryName,
        List<String>.of(byId[item.eventCategoryId] ?? legacyByName[item.eventCategoryName.trim().toLowerCase()] ?? const <String>[]),
        id: item.eventCategoryId,
      )).toList();
      final index = updated.indexWhere((c) => desiredName != null
          ? c.name.trim().toLowerCase() == desiredName.trim().toLowerCase()
          : c.id == previousId);
      setState(() {
        categories.clear();
        categories.addAll(updated);
        selected = index < 0 ? 0 : index;
        loading = false;
        loadFailed = false;
        _selectAfterRefresh = null;
      });
      save();
    } else if (state is GetEventCategoryError) {
      setState(() { loading = false; loadFailed = true; });
      error(state.message);
    } else if (state is SubmitEventCategoryLoading) {
      setState(() => isCategorySubmitting = true);
    } else if (state is SubmitEventCategorySuccess) {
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
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(state.response.message),
        backgroundColor: Colors.green,
      ));
      load();
    } else if (state is SubmitEventCategoryError) {
      setState(() => isCategorySubmitting = false);
      error(state.message);
    }
  }

  void startEdit(int index) {
    if (closing || isCategorySubmitting) return;
    if (editing == index || !saveEdit()) return;
    setState(() {
      editing = index;
      editText.text = current!.events[index];
    });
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
    if (closing || loading || loadFailed || newCategory || isCategorySubmitting) return;
    if (!saveEdit()) return;
    if (addText.text.trim().isNotEmpty && !addEvents()) return;

    final eventData = <EventDataItem>[
      for (final category in categories)
        for (final name in category.events)
          EventDataItem(eventCategoryId: category.id, eventName: name.trim()),
    ];
    if (eventData.isEmpty) {
      error('Please add at least one event');
      return;
    }
    if (widget.loginUserId.trim().isEmpty || widget.projectId.trim().isEmpty ||
        eventData.any((e) => e.eventCategoryId.trim().isEmpty || e.eventName.isEmpty)) {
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
    bloc.add(SubmitEventDataEvent(
      loginUserId: widget.loginUserId,
      projectId: widget.projectId,
      eventData: eventData,
    ));
  }

  Future<void> _finishSubmission(String message) async {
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
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(cleanupFailed
        ? 'Events submitted, but draft cleanup failed. Do not resubmit old drafts.'
        : (message.isEmpty ? 'Events submitted successfully' : message)),
      backgroundColor: cleanupFailed ? Colors.orange : Colors.green,
    ));
    setState(() => closing = false);
    Navigator.of(context).pop(true);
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
  Widget action(String text, VoidCallback? press, {double height = 78}) =>
      SizedBox(
        width: 70,
        height: height,
        child: FilledButton(
          onPressed: press,
          style: FilledButton.styleFrom(
            backgroundColor: primaryAccent,
            foregroundColor: bg,
            padding: EdgeInsets.zero,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(11),
            ),
          ),
          child: Text(text, style: const TextStyle(fontSize: 16)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final section = TextStyle(
      fontSize: 15,
      color: white,
      fontWeight: FontWeight.w600,
    );
    final help = TextStyle(fontSize: 12, color: muted);
    final c = current;
    final canAddEvents = c != null && !newCategory && !closing;
    return BlocListener<ProjectEventBloc, ProjectEventState>(
      listener: projectEventListener,
      child: PopScope(
        canPop: !isCategorySubmitting && !closing,
        child: Scaffold(
          backgroundColor: bg,
          appBar: CustomAppBar(
            title: widget.projectName,
            actions: [
              TextButton(
                onPressed: (loading || closing || loadFailed || newCategory || isCategorySubmitting)
                    ? null
                    : done,
                child: Text(
                  closing ? 'Saving...' : 'Done',
                  style: TextStyle(
                    color: newCategory ? muted : context.accentColor(primaryAccent),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          body: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(15, 5, 15, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Events',
                              style: TextStyle(
                                fontSize: 23,
                                fontWeight: FontWeight.w600,
                                color: white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(color: border, height: 1),
                Expanded(
                  child: loading
                      ? Center(
                          child: SizedBox(
                            width: 144,
                            child: LinearProgressIndicator(
                              color: context.accentColor(primaryAccent),
                              backgroundColor: surface,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        )
                      : loadFailed
                      ? Center(
                          child: TextButton(
                            onPressed: () {
                              setState(() {
                                loadFailed = false;
                                loading = true;
                              });
                              load();
                            },
                            child: const Text('Could not load categories. Retry'),
                          ),
                        )
                      : ReorderableListView.builder(
                          padding: const EdgeInsets.fromLTRB(14, 13, 14, 35),
                          header: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Category', style: section),
                              const SizedBox(height: 8),
                              Container(
                                decoration: BoxDecoration(
                                  color: surface,
                                  border: Border.all(color: border),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    if (!newCategory)
                                      Row(
                                        children: [
                                          Expanded(
                                            child: PopupMenuButton<int>(
                                              tooltip: 'Select category',
                                              enabled: categories.isNotEmpty && !closing,
                                              initialValue: c == null
                                                  ? null
                                                  : selected,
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
                                                      style: TextStyle(
                                                        color: white,
                                                      ),
                                                    ),
                                                  ),
                                              ],
                                              child: Container(
                                                constraints: const BoxConstraints(
                                                  minHeight: 48,
                                                ),
                                                padding: const EdgeInsets.symmetric(
                                                  horizontal: 14,
                                                ),
                                                child: Row(
                                                  children: [
                                                    Expanded(
                                                      child: Text(
                                                        c?.name ?? 'No categories',
                                                        overflow:
                                                            TextOverflow.ellipsis,
                                                        style: TextStyle(
                                                          color: white,
                                                        ),
                                                      ),
                                                    ),
                                                    const SizedBox(width: 8),
                                                    Icon(
                                                      Icons.expand_more,
                                                      color: muted,
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                          Container(
                                            width: 1,
                                            height: 24,
                                            color: border,
                                          ),
                                          IconButton(
                                            tooltip: 'New category',
                                            onPressed: closing ? null : () =>
                                                setState(() => newCategory = true),
                                            icon: const Icon(
                                              Icons.add,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ],
                                      )
                                    else
                                      Padding(
                                        padding: const EdgeInsets.fromLTRB(
                                          12,
                                          12,
                                          12,
                                          4,
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text('New category', style: section),
                                            const SizedBox(height: 9),
                                            Row(
                                              children: [
                                                Expanded(
                                                  child: TextField(
                                                    controller: categoryText,
                                                    enabled: !isCategorySubmitting && !closing,
                                                    textInputAction:
                                                        TextInputAction.done,
                                                    onSubmitted: (_) =>
                                                        createCategory(),
                                                    autofocus: true,
                                                    textCapitalization:
                                                        TextCapitalization.words,
                                                    style: TextStyle(color: white),
                                                    decoration: field(
                                                      'Category name',
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                action(
                                                  isCategorySubmitting ? 'Wait...' : 'Add',
                                                  isCategorySubmitting ? null : createCategory,
                                                  height: 50,
                                                ),
                                              ],
                                            ),
                                            TextButton(
                                              onPressed: isCategorySubmitting ? null : () => setState(() {
                                                newCategory = false;
                                                categoryText.clear();
                                              }),
                                              child: Text('Cancel', style: help),
                                            ),
                                          ],
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 25),
                              Text('Add events', style: section),
                              const SizedBox(height: 12),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: addText,
                                      enabled: canAddEvents,
                                      minLines: 2,
                                      maxLines: 5,
                                      style: TextStyle(color: white, fontSize: 16),
                                      decoration: field(''),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  action('Add', canAddEvents ? addEvents : null),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text('One event per line.', style: help),
                              const SizedBox(height: 35),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${c?.name ?? 'Category'} events',
                                      style: section,
                                    ),
                                  ),
                                  Text('${c?.events.length ?? 0}', style: help),
                                ],
                              ),
                              const SizedBox(height: 10),
                              if (c != null && c.events.length > 1) ...[
                                Text(
                                  'Drag the handle to reorder events.',
                                  style: help,
                                ),
                                const SizedBox(height: 12),
                              ],
                            ],
                          ),
                          buildDefaultDragHandles: false,
                          itemCount: c?.events.length ?? 0,
                          onReorder: reorder,
                          proxyDecorator: (child, index, animation) =>
                              Material(color: surface, child: child),
                          itemBuilder: (context, index) {
                            final events = c!.events;
                            final isEditing = editing == index;
                            return Container(
                              key: ValueKey('${selected}_${events[index]}'),
                              constraints: const BoxConstraints(minHeight: 59),
                              decoration: BoxDecoration(
                                border: Border(bottom: BorderSide(color: border)),
                              ),
                              child: ReorderableDelayedDragStartListener(
                                index: index,
                                enabled: events.length > 1 && !isEditing && !isCategorySubmitting && !closing,
                                child: Row(
                                  children: [
                                    if (events.length > 1)
                                      ReorderableDragStartListener(
                                        enabled: !isCategorySubmitting && !closing,
                                        index: index,
                                        child: Padding(
                                          padding: const EdgeInsets.all(10),
                                          child: Icon(
                                            Icons.drag_indicator,
                                            color: muted,
                                          ),
                                        ),
                                      ),
                                    Expanded(
                                      child: isEditing
                                          ? TextField(
                                              controller: editText,
                                              autofocus: true,
                                              textInputAction: TextInputAction.done,
                                              onSubmitted: (_) => saveEdit(),
                                              style: TextStyle(
                                                color: white,
                                                fontSize: 14,
                                              ),
                                              decoration: field('Event name'),
                                            )
                                          : Text(
                                              events[index],
                                              style: TextStyle(
                                                color: white,
                                                fontSize: 14,
                                              ),
                                            ),
                                    ),
                                    if (isEditing)
                                      IconButton(
                                        tooltip: 'Cancel edit',
                                        onPressed: () => setState(() {
                                          editing = null;
                                          editText.clear();
                                        }),
                                        icon: const Icon(Icons.close),
                                      ),
                                    TextButton(
                                      onPressed: (isCategorySubmitting || closing)
                                          ? null
                                          : isEditing
                                          ? saveEdit
                                          : () => startEdit(index),
                                      child: Text(
                                        isEditing ? 'Save' : 'Edit',
                                        style: TextStyle(
                                          color: muted,
                                          fontSize: 13,
                                        ),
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
