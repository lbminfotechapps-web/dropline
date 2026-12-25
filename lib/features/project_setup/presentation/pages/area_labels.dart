import 'dart:convert';

import 'package:dropline/core/di/global_di.dart';
import 'package:dropline/core/router/bottom_navigation.dart';
import 'package:dropline/features/areas/presentation/pages/area_editable_pages.dart';
import 'package:dropline/core/secure_storage/secure_storage.dart';
import 'package:dropline/core/theme/app_theme.dart';
import 'package:dropline/core/theme/appcolors.dart';
import 'package:dropline/core/utility/widgets/appbar.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AreaLabels extends StatefulWidget {
  const AreaLabels({
    super.key,
    this.projectName = 'Laxmi Gauri',
    this.projectId = '',
    this.initialLabels,
    this.initialAboutAreas,
    this.companyId = '',
    this.companyName = '',
    this.returnResult = false,
  });

  final String companyId;

  final String companyName;
  final String projectName, projectId;
  final List<String>? initialLabels;
  final String? initialAboutAreas;
  final bool returnResult;

  @override
  State<AreaLabels> createState() => _AreaLabelsState();
}

class _EditAreaLabelDialog extends StatefulWidget {
  const _EditAreaLabelDialog({
    required this.title,
    required this.example,
    required this.initialValue,
  });

  final String title;
  final String example;
  final String initialValue;

  @override
  State<_EditAreaLabelDialog> createState() => _EditAreaLabelDialogState();
}

class _EditAreaLabelDialogState extends State<_EditAreaLabelDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final value = _controller.text.trim();
    if (value.isNotEmpty) Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text('Edit ${widget.title}', style: const TextStyle(fontSize: 18)),
    content: TextField(
      controller: _controller,
      autofocus: true,
      textCapitalization: TextCapitalization.words,
      decoration: InputDecoration(hintText: 'e.g. ${widget.example}'),
      onSubmitted: (_) => _save(),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Cancel'),
      ),
      TextButton(onPressed: _save, child: const Text('Save')),
    ],
  );
}

class _AreaLabelsState extends State<AreaLabels> {
  static const defaults = [
    'Main area Name',
    'Sub-area Name',
    'Smaller area Name',
    'Smallest area Name',
  ];
  static const examples = [
    'Building, Phase',
    'Level, Zone',
    'Apartment, Unit',
    'Room, Bay',
  ];
  static const initialValues = ['Building', 'Level', 'Apartment', 'Room'];
  late List<String> labels;
  bool loading = true;
  bool _helpDialogOpen = false;
  WorkspaceExitScope? _workspaceScope;
  late final Future<bool> Function(int) _workspaceHandler = _openWorkspace;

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

  Future<bool> _openWorkspace(int destination) async {
    if (destination != 1) return true;
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return true;
    final workspace = _workspaceScope;
    Navigator.of(context).popUntil((route) => route.isFirst);
    workspace?.goToWorkspace();
    return false;
  }

  @override
  void dispose() {
    _workspaceScope?.controller.unregister(_workspaceHandler);
    super.dispose();
  }

  String get keyName =>
      'area_setup_v2_${widget.projectId.isEmpty ? widget.projectName : widget.projectId}';

  @override
  void initState() {
    super.initState();
    labels = List.generate(
      4,
      (i) => widget.initialLabels != null && i < widget.initialLabels!.length
          ? widget.initialLabels![i]
          : initialValues[i],
    );
    _load();
  }

  Future<void> _load() async {
    var showHelp = false;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(keyName);
      showHelp =
          widget.projectId.trim().isNotEmpty &&
          !(prefs.getBool('area_help_seen_${widget.projectId}') ?? false);
      if (raw != null && widget.initialLabels == null) {
        final data = jsonDecode(raw) as Map<String, dynamic>;
        final saved = data['labels'] as List?;
        if (saved != null &&
            saved.length == 4 &&
            saved.every((e) => e is String && e.trim().isNotEmpty)) {
          labels = saved.cast<String>().toList();
        }
      }
    } catch (_) {
      /* Keep defaults if the local draft is unavailable. */
    }
    if (mounted) {
      setState(() => loading = false);
      if (showHelp) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _showAreaHelp();
        });
      }
    }
  }

  Future<void> _showAreaHelp() async {
    if (_helpDialogOpen) return;
    _helpDialogOpen = true;
    if (widget.projectId.trim().isNotEmpty) {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('area_help_seen_${widget.projectId}', true);
      } catch (_) {
        // The help remains available from the lightbulb.
      }
    }
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('How areas work'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Add a main area, then add smaller areas inside it. '
                'Rename any level to suit your project.',
              ),
              const SizedBox(height: 16),
              Image.asset(
                WhiteAppTheme.isEnabled(dialogContext)
                    ? 'assets/images/area_light.jpeg'
                    : 'assets/images/area_dark.jpeg',
              ),
            ],
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
    _helpDialogOpen = false;
  }

  Future<void> _edit(int index) async {
    final value = await showDialog<String>(
      context: context,
      builder: (_) => _EditAreaLabelDialog(
        title: defaults[index],
        example: examples[index],
        initialValue: labels[index],
      ),
    );
    if (value != null && mounted) setState(() => labels[index] = value);
  }

  Future<void> _continue() async {
    final result = <String, dynamic>{
      'labels': List<String>.of(labels),
      'aboutAreas': widget.initialAboutAreas ?? '',
    };
    final userId = await sl<SecureStorage>().getUserId();
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(keyName);
      Map<String, dynamic> data = {};
      if (raw != null) {
        try {
          data = Map<String, dynamic>.from(jsonDecode(raw) as Map);
        } catch (_) {
          /* Replace an invalid draft. */
        }
      }
      data.addAll(result);
      if (!await prefs.setString(keyName, jsonEncode(data)))
        throw StateError('Save failed');
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not save area labels. Please try again.'),
          ),
        );
      return;
    }
    if (!mounted) return;
    if (widget.returnResult) {
      context.pop(result);
    } else {
      Navigator.of(context).push(
        MaterialPageRoute<Map<String, dynamic>>(
          builder: (_) => AreaEditablePage(
            projectName: widget.projectName,
            projectId: widget.projectId,
            loginUserId: userId,
            labels: List<String>.of(labels),
            aboutAreas: widget.initialAboutAreas ?? '',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final foreground = context.foregroundColor(const Color(0xFFF0F4FC));
    final muted = context.mutedColor(const Color(0xFF9FC1D5));
    final surface = context.surfaceColor(const Color(0xFF123448));
    final border = context.borderColor(const Color(0xFF31576B));
    final accent = context.accentColor(AppColors.primary);
    return Scaffold(
      backgroundColor: context.backgroundColor(const Color(0xFF092A3B)),
      appBar: CustomAppBar(
        title: 'Area labels',
        subtitle: widget.projectName,
        actions: [
          IconButton(
            onPressed: _showAreaHelp,
            tooltip: 'How areas work',
            icon: const Icon(Icons.lightbulb_outline),
            color: foreground,
          ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: Column(
                children: [
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 6, 20, 8),
                      children: [
                        Text(
                          'Set up your areas',
                          style: TextStyle(
                            color: foreground,
                            fontSize: 21,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Large areas contain smaller areas.',
                          style: TextStyle(color: muted, fontSize: 13),
                        ),

                        const SizedBox(height: 10),
                        for (var i = 0; i < 4; i++)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Material(
                              color: surface,
                              borderRadius: BorderRadius.circular(10),
                              child: InkWell(
                                onTap: () => _edit(i),
                                borderRadius: BorderRadius.circular(10),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 7,
                                  ),
                                  decoration: BoxDecoration(
                                    border: Border.all(color: border),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.account_tree_outlined,
                                        color: accent,
                                        size: 23,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              defaults[i],
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                color: muted,
                                                fontSize: 14,
                                                fontWeight: FontWeight.w400,
                                              ),
                                            ),
                                            Text(
                                              labels[i],
                                              style: TextStyle(
                                                color: foreground,
                                                fontSize: 14,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Icon(
                                        Icons.edit_outlined,
                                        color: accent,
                                        size: 17,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        'Edit',
                                        style: TextStyle(
                                          color: accent,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                    child: SizedBox(
                      width: double.infinity,
                      height: 55,
                      child: FilledButton(
                        onPressed: _continue,
                        style: FilledButton.styleFrom(
                          backgroundColor: accent,
                          foregroundColor: WhiteAppTheme.isEnabled(context)
                              ? Colors.white
                              : AppColors.primaryText,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: Text(
                          widget.returnResult
                              ? 'Save labels'
                              : 'Start adding areas',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
