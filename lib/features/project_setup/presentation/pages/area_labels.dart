import 'dart:convert';

import 'package:dropline/core/di/global_di.dart';
import 'package:dropline/core/router/app_router.dart';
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
    title: Text('Edit ${widget.title}'),
    content: TextField(
      controller: _controller,
      autofocus: true,
      textCapitalization: TextCapitalization.words,
      decoration: InputDecoration(
        labelText: 'Label',
        hintText: 'e.g. ${widget.example}',
      ),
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
    try {
      final raw = (await SharedPreferences.getInstance()).getString(keyName);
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
    if (mounted) setState(() => loading = false);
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
      context.push(
        Uri(
          path: AppRouter.areas,
          queryParameters: {
            'projectName': widget.projectName,
            'projectId': widget.projectId,
            'loginUserId': userId,
          },
        ).toString(),
        extra: result,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final foreground = context.foregroundColor(const Color(0xFFF0F4FC));
    final muted = context.mutedColor(const Color(0xFF9FC1D5));
    final surface = context.surfaceColor(const Color(0xFF123448));
    final border = context.borderColor(const Color(0xFF31576B));
    return Scaffold(
      backgroundColor: context.backgroundColor(const Color(0xFF092A3B)),
      appBar: CustomAppBar(title: 'Area labels', subtitle: widget.projectName),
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

                        Image.asset(
                          WhiteAppTheme.isEnabled(context)
                              ? 'assets/images/area_light.jpeg'
                              : 'assets/images/area_dark.jpeg',
                        ),

                        // const SizedBox(height: 12),
                        // Container(
                        //   padding: const EdgeInsets.all(8),
                        //   decoration: BoxDecoration(
                        //     color: surface,
                        //     borderRadius: BorderRadius.circular(12),
                        //     border: Border.all(color: border),
                        //   ),
                        //   child: Column(
                        //     children: [
                        //       for (var i = 0; i < 4; i++) ...[
                        //         if (i > 0)
                        //           Icon(Icons.south, size: 14, color: muted),
                        //         Container(
                        //           width: double.infinity,
                        //           padding: const EdgeInsets.symmetric(
                        //             horizontal: 10,
                        //             vertical: 5,
                        //           ),
                        //           decoration: BoxDecoration(
                        //             color: i == 0
                        //                 ? AppColors.primary.withValues(
                        //                     alpha: .18,
                        //                   )
                        //                 : context.backgroundColor(
                        //                     const Color(0xFF092A3B),
                        //                   ),
                        //             borderRadius: BorderRadius.circular(7),
                        //             border: Border.all(
                        //               color: i == 0
                        //                   ? AppColors.primary
                        //                   : border,
                        //             ),
                        //           ),
                        //           child: Text(
                        //             defaults[i],
                        //             textAlign: TextAlign.center,
                        //             maxLines: 1,
                        //             overflow: TextOverflow.ellipsis,
                        //             style: TextStyle(
                        //               color: foreground,
                        //               fontSize: 12,
                        //               fontWeight: FontWeight.w600,
                        //             ),
                        //           ),
                        //         ),
                        //       ],
                        //     ],
                        //   ),
                        // ),
                        // const SizedBox(height: 6),
                        // Text(
                        //   'Add as many as you need.',
                        //   textAlign: TextAlign.center,
                        //   style: TextStyle(color: muted, fontSize: 12),
                        // ),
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
                                        color: AppColors.primary,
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
                                      const Icon(
                                        Icons.edit_outlined,
                                        color: AppColors.primary,
                                        size: 17,
                                      ),
                                      const SizedBox(width: 4),
                                      const Text(
                                        'Edit',
                                        style: TextStyle(
                                          color: AppColors.primary,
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
                          backgroundColor: AppColors.primary,
                          foregroundColor: const Color(0xFF092A3B),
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
