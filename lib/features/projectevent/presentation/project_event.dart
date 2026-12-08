import 'package:dropline/core/theme/appcolors.dart';
import 'package:dropline/core/theme/app_theme.dart';
import 'package:dropline/core/utility/widgets/appbar.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ProjectEventPage extends StatefulWidget {
  const ProjectEventPage({
    super.key,
    this.projectId = '',
    this.companyId = '',
    this.projectName = 'Laxmi Gauri',
    this.companyName = 'Apex Build',
  });
  final String projectId, companyId, projectName, companyName;
  @override
  State<ProjectEventPage> createState() => _ProjectEventPageState();
}

class _EventCategory {
  _EventCategory(this.name, this.events);
  String name;
  List<String> events;
  Map<String, dynamic> toJson() => {'name': name, 'events': events};
  factory _EventCategory.fromJson(dynamic value) => _EventCategory(
    value['name'] as String,
    List<String>.from(value['events'] as List),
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
  Future<void> pendingSave = Future.value();
  String get keyName =>
      'project_event_categories_v1:${jsonEncode([widget.companyId.isEmpty ? widget.companyName : widget.companyId, widget.projectId.isEmpty ? widget.projectName : widget.projectId])}';
  _EventCategory? get current =>
      categories.isEmpty ? null : categories[selected];

  @override
  void initState() {
    super.initState();
    load();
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
    try {
      final raw = (await SharedPreferences.getInstance()).getString(keyName);
      final values = raw == null
          ? [
              _EventCategory('Quality', [
                'Workmanship issue',
                'Drawing mismatch',
              ]),
              _EventCategory('Safety', ['Trip hazard']),
              _EventCategory('Progress', ['Work completed']),
            ]
          : (jsonDecode(raw) as List).map(_EventCategory.fromJson).toList();
      if (mounted)
        setState(() {
          categories.addAll(values);
          loading = false;
        });
    } catch (_) {
      if (mounted)
        setState(() {
          loading = false;
          loadFailed = true;
        });
      error('Unable to load existing events.');
    }
  }

  Future<void> save() {
    final snapshot = jsonEncode(categories.map((c) => c.toJson()).toList());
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
    if (newCategory) return false;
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
    if (index == selected || !saveEdit()) return;
    setState(() {
      selected = index;
      addText.clear();
    });
  }

  bool createCategory() {
    final name = categoryText.text.trim();
    if (name.isEmpty) {
      error('Enter category name');
      return false;
    }
    if (categories.any((c) => c.name.toLowerCase() == name.toLowerCase())) {
      error('Category already exists');
      return false;
    }
    if (!saveEdit()) return false;
    setState(() {
      categories.add(_EventCategory(name, []));
      selected = categories.length - 1;
      newCategory = false;
      categoryText.clear();
      editing = null;
      addText.clear();
    });
    FocusManager.instance.primaryFocus?.unfocus();
    save();
    return true;
  }

  void startEdit(int index) {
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
    if (closing || loading || loadFailed || newCategory) return;
    if (!saveEdit()) return;
    if (addText.text.trim().isNotEmpty && !addEvents()) return;
    setState(() => closing = true);
    try {
      try {
        await pendingSave;
      } catch (_) {
        /* Final write retries. */
      }
      final ok = await (await SharedPreferences.getInstance()).setString(
        keyName,
        jsonEncode(categories.map((c) => c.toJson()).toList()),
      );
      if (!ok) throw StateError('Write failed');
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      error('Unable to save events. Try again.');
    } finally {
      if (mounted) setState(() => closing = false);
    }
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
    final canAddEvents = c != null && !newCategory;
    return Scaffold(
      backgroundColor: bg,
      appBar: CustomAppBar(
        title: widget.projectName,
        actions: [
          TextButton(
            onPressed: (loading || closing || loadFailed || newCategory)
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
                        child: const Text('Could not load events. Retry'),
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
                                          enabled: categories.isNotEmpty,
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
                                        onPressed: () =>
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
                                              'Add',
                                              createCategory,
                                              height: 50,
                                            ),
                                          ],
                                        ),
                                        TextButton(
                                          onPressed: () => setState(() {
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
                            enabled: events.length > 1 && !isEditing,
                            child: Row(
                              children: [
                                if (events.length > 1)
                                  ReorderableDragStartListener(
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
                                  onPressed: isEditing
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
    );
  }
}
