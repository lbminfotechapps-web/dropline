import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:dropline/core/di/global_di.dart';
import 'package:dropline/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:dropline/core/theme/appcolors.dart';
import 'package:dropline/features/event/data/repositories/event_draft_store.dart';
import 'package:dropline/features/event/presentation/widgets/event_attachment_preview.dart';
import 'package:dropline/features/event/presentation/pages/photo_editor_page.dart';
import 'package:dropline/features/pdf_editor_page.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';

class PunchEventRecords extends StatefulWidget {
  const PunchEventRecords({
    super.key,
    required this.records,
    this.showCounts = true,
    this.onChanged,
    this.onUpdate,
  });
  final List<EventDraftRecord> records;
  final bool showCounts;
  final Future<void> Function()? onChanged;
  final Future<void> Function(EventDraftRecord record, {String? note, String? filePath})? onUpdate;

  @override
  State<PunchEventRecords> createState() => _PunchEventRecordsState();
}

class _PunchEventRecordsState extends State<PunchEventRecords> {
  bool _showOld = false;
  bool _editingRemote = false;
  final _store = EventDraftStore();

  Future<void> _edit(EventDraftRecord record) async {
    if (record.isRemote) {
      await _editRemote(record);
      return;
    }
    final scope = record.scope;
    if (scope == null) return;
    final item = record.item;
    try {
      bool? saved;
      if (item.type == EventItemType.note) {
        final value = await showDialog<String>(
          context: context,
          builder: (_) => _EditNoteDialog(text: item.text),
        );
        if (value == null) return;
        final items = await _store.load(scope);
        final index = items.indexWhere((entry) => entry.id == item.id);
        if (index < 0) throw StateError('Entry no longer exists');
        items[index] = items[index].withText(value);
        await _store.save(scope, items);
        saved = true;
      } else {
        final file = record.file;
        if (file == null || !await file.exists()) throw StateError('File not found');
        if (!mounted) return;
        if (item.type == EventItemType.photo) {
          saved = await Navigator.of(context).push<bool>(MaterialPageRoute(
            builder: (_) => PhotoEditorPage(
              file: file,
              onSave: (bytes) => _store.replaceFile(scope, item, bytes),
            ),
          ));
          if (saved == true) await FileImage(file).evict();
        } else if (item.type == EventItemType.pdf) {
          final bytes = await file.readAsBytes();
          if (!mounted) return;
          saved = await Navigator.of(context).push<bool>(MaterialPageRoute(
            builder: (_) => PdfEditorPage(
              initialBytes: bytes,
              fileName: item.name,
              onSave: (bytes) => _store.replaceFile(scope, item, bytes),
            ),
          ));
        }
      }
      if (saved == true && mounted) await widget.onChanged?.call();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unable to edit this entry. Please try again.')),
        );
      }
    }
  }

  Future<void> _editRemote(EventDraftRecord record) async {
    final updateRecord = widget.onUpdate;
    if (_editingRemote || updateRecord == null || record.remoteRecordId.isEmpty) return;
    _editingRemote = true;
    Directory? temporaryDirectory;
    try {
      final item = record.item;
      if (item.type == EventItemType.note) {
        final value = await showDialog<String>(
          context: context,
          builder: (_) => _EditNoteDialog(text: item.text),
        );
        if (value == null || value == item.text) return;
        await updateRecord(record, note: value);
        if (mounted) await widget.onChanged?.call();
        return;
      }
      final url = record.remoteUrl;
      if (url == null) throw StateError('File is unavailable');
      final response = await sl<Dio>().get<List<int>>(
        url.toString(),
        options: Options(responseType: ResponseType.bytes),
      );
      final bytes = response.data;
      if (bytes == null || bytes.isEmpty) throw StateError('File is empty');
      temporaryDirectory = await Directory.systemTemp.createTemp('punch_record_edit_');
      final extension = item.type == EventItemType.photo ? 'png' : 'pdf';
      final file = File('${temporaryDirectory.path}/record.$extension');
      await file.writeAsBytes(bytes, flush: true);
      if (!mounted) return;
      Future<void> save(List<int> editedBytes) async {
        await file.writeAsBytes(editedBytes, flush: true);
        await updateRecord(record, filePath: file.path);
      }
      final saved = await Navigator.of(context).push<bool>(MaterialPageRoute(
        builder: (_) => item.type == EventItemType.photo
            ? PhotoEditorPage(file: file, onSave: save)
            : PdfEditorPage(initialBytes: Uint8List.fromList(bytes), fileName: item.name, onSave: save),
      ));
      if (saved == true && mounted) await widget.onChanged?.call();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unable to edit this entry. Please try again.')),
        );
      }
    } finally {
      if (temporaryDirectory != null) {
        try { await temporaryDirectory.delete(recursive: true); } catch (_) {}
      }
      _editingRemote = false;
    }
  }

  String _dateLabel(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    if (date == today) return 'Today';
    if (date == today.subtract(const Duration(days: 1))) return 'Yesterday';
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  void _open(EventDraftRecord record) {
    if (record.item.type == EventItemType.photo) {
      showDialog<void>(
        context: context,
        useSafeArea: false,
        builder: (context) => Dialog.fullscreen(
          backgroundColor: Colors.black,
          child: Scaffold(
            backgroundColor: Colors.black,
            appBar: AppBar(
              backgroundColor: Colors.black,
              foregroundColor: Colors.white,
              leading: IconButton(
                tooltip: 'Close image',
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.of(context).pop(),
              ),
              title: const Text('Photo'),
            ),
            body: SafeArea(
              child: record.remoteUrl != null
                  ? EventAttachmentPreview.remote(url: record.remoteUrl!, item: record.item)
                  : record.file == null || !record.file!.existsSync()
                  ? const Center(
                      child: Text(
                        'This file is no longer available.',
                        style: TextStyle(color: Colors.white),
                      ),
                    )
                  : InteractiveViewer(
                      minScale: 1,
                      maxScale: 5,
                      child: SizedBox.expand(
                        child: Image.file(
                          record.file!,
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) => const Center(
                            child: Text(
                              'Unable to open photo.',
                              style: TextStyle(color: Colors.white),
                            ),
                          ),
                        ),
                      ),
                    ),
            ),
          ),
        ),
      );
      return;
    }
    if (record.item.type == EventItemType.note) {
      showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: context.appColors.surface,
          surfaceTintColor: Colors.transparent,
          scrollable: true,
          content: SelectableText(
            record.item.text,
            style: TextStyle(
              color: context.appColors.textPrimary,
              fontSize: 16,
              height: 1.5,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
          ],
        ),
      );
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.appColors.surface,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * .7,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: record.remoteUrl != null
                ? EventAttachmentPreview.remote(url: record.remoteUrl!, item: record.item)
                : record.file == null || !record.file!.existsSync()
                ? const Center(child: Text('This file is no longer available.'))
                : record.item.type == EventItemType.pdf
                ? SfPdfViewer.file(record.file!)
                : EventAttachmentPreview(
                    file: record.file!,
                    item: record.item,
                    onEditPdf: () {},
                  ),
          ),
        ),
      ),
    );
  }

  Widget _card(EventDraftRecord record) {
    final item = record.item;
    final time = record.isRemote ? record.date : record.createdAt;
    final label = time == null
        ? '--:--'
        : '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
    final photo = item.type == EventItemType.photo;
    final icon = switch (item.type) {
      EventItemType.note => Icons.description_outlined,
      EventItemType.audio => Icons.play_circle_fill_rounded,
      EventItemType.pdf => Icons.picture_as_pdf_outlined,
      EventItemType.photo => Icons.image_outlined,
    };
    final title = switch (item.type) {
      EventItemType.note => 'Note',
      EventItemType.audio => 'Voice note',
      EventItemType.pdf => 'PDF',
      EventItemType.photo => 'Photo',
    };
    return Material(
      color: context.appColors.cardBackground,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: Stack(children: [
      Positioned.fill(child: InkWell(
        onTap: () => _open(record),
        child: photo && record.remoteUrl != null
            ? Image.network(
                record.remoteUrl.toString(),
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Icon(Icons.broken_image_outlined, color: context.appColors.textSecondary),
              )
            : photo && record.file != null && record.file!.existsSync()
            ? Stack(
                fit: StackFit.expand,
                children: [
                  Image.file(
                    record.file!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Icon(
                      Icons.broken_image_outlined,
                      color: context.appColors.textSecondary,
                    ),
                  ),
                ],
              )
            : Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: context.appColors.border,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          icon,
                          color: context.appColors.textSecondary,
                          size: item.type == EventItemType.audio ? 30 : 22,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: context.appColors.textPrimary,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Expanded(
                      child: Padding(
                      padding: const EdgeInsets.only(bottom: 22),
                      child: Text(
                        item.type == EventItemType.note
                            ? item.text
                            : item.type == EventItemType.audio
                            ? 'Tap to play recording'
                            : 'Tap to open document',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: context.appColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      ),
                    ),
                  ],
                ),
              ),
      )),
      if (label.isNotEmpty)
        Positioned(
          left: 6,
          bottom: 6,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
            decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(4)),
            child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w500)),
          ),
        ),
      if ((record.scope != null ||
              (record.isRemote && record.remoteRecordId.isNotEmpty && widget.onUpdate != null)) &&
          item.type != EventItemType.audio)
        Positioned(
          bottom: 6,
          right: 6,
          child: Material(
            color: Colors.black54,
            shape: const CircleBorder(),
            child: InkWell(
              onTap: () => _edit(record),
              customBorder: const CircleBorder(),
              child: const SizedBox.square(
                dimension: 28,
                child: Tooltip(
                  message: 'Edit',
                  child: Icon(Icons.edit, color: Colors.white, size: 14),
                ),
              ),
            ),
          ),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final groups = <DateTime, List<EventDraftRecord>>{today: []};
    for (final record in widget.records) {
      final day = DateTime(record.date.year, record.date.month, record.date.day);
      groups.putIfAbsent(day, () => []).add(record);
    }
    final dates = groups.keys.toList()..sort((a, b) => b.compareTo(a));
    final hasOld = dates.any((date) => date != today);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 8),
          child: Row(children: [
            Expanded(child: Text('Today', style: TextStyle(
              color: context.appColors.textPrimary, fontSize: 20, fontWeight: FontWeight.w500,
            ))),
            if (widget.showCounts)
              Text('${groups[today]!.length} items', style: TextStyle(color: context.appColors.textSecondary)),
          ]),
        ),
        Expanded(child: SingleChildScrollView(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final date in dates.where(
          (date) => date == today || _showOld,
        )) ...[
          if (date != today)
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _dateLabel(date),
                    style: TextStyle(
                      color: context.appColors.textPrimary,
                      fontSize: 20,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                if (widget.showCounts)
                  Text(
                    '${groups[date]!.length} items',
                    style: TextStyle(
                      color: context.appColors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          if (groups[date]!.isEmpty)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Text(
                'No events yet. Tap Add to record your work.',
                style: TextStyle(
                  color: context.appColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final records = groups[date]!;
                final width = (constraints.maxWidth - 20) / 3;
                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: records.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    mainAxisExtent: width < 110 ? 110 : width,
                  ),
                  itemBuilder: (context, index) => _card(records[index]),
                );
              },
            ),
        ],
          ]),
        )),
        if (hasOld)
          TextButton.icon(
            onPressed: () => setState(() => _showOld = !_showOld),
            label: Text(_showOld ? 'Hide Old Records' : 'View Old Records'),
            icon: Icon(_showOld ? Icons.expand_less : Icons.expand_more),
            style: TextButton.styleFrom(
              foregroundColor: context.appColors.textSecondary,
            ),
          ),
      ],
    );
  }
}

class _EditNoteDialog extends StatefulWidget {
  const _EditNoteDialog({required this.text});

  final String text;

  @override
  State<_EditNoteDialog> createState() => _EditNoteDialogState();
}

class _EditNoteDialogState extends State<_EditNoteDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.text);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: context.appColors.surface,
      title: const Text('Edit note'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        minLines: 3,
        maxLines: 8,
        style: TextStyle(color: context.appColors.textPrimary),
        cursorColor: context.appColors.primary,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, _controller.text),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
