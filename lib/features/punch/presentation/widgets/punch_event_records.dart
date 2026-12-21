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
  });
  final List<EventDraftRecord> records;
  final bool showCounts;
  final Future<void> Function()? onChanged;

  @override
  State<PunchEventRecords> createState() => _PunchEventRecordsState();
}

class _PunchEventRecordsState extends State<PunchEventRecords> {
  bool _showOld = false;
  final _store = EventDraftStore();

  Future<void> _edit(EventDraftRecord record) async {
    final scope = record.scope;
    if (scope == null) return;
    final item = record.item;
    try {
      bool? saved;
      if (item.type == EventItemType.note) {
        final controller = TextEditingController(text: item.text);
        final value = await showDialog<String>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Edit note'),
            content: TextField(controller: controller, autofocus: true, minLines: 3, maxLines: 8),
            actions: [
              TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
              TextButton(onPressed: () => Navigator.pop(dialogContext, controller.text), child: const Text('Save')),
            ],
          ),
        );
        controller.dispose();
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
              child: record.file == null || !record.file!.existsSync()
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
          backgroundColor: context.surfaceColor(AppColors.surface),
          surfaceTintColor: Colors.transparent,
          scrollable: true,
          content: SelectableText(
            record.item.text,
            style: TextStyle(
              color: context.foregroundColor(AppColors.textPrimary),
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
      backgroundColor: context.surfaceColor(AppColors.surface),
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * .7,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: record.file == null || !record.file!.existsSync()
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
    final time = record.createdAt;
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
      color: context.surfaceColor(const Color(0xFF234256)),
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: Stack(children: [
      Positioned.fill(child: InkWell(
        onTap: () => _open(record),
        child: photo && record.file != null && record.file!.existsSync()
            ? Stack(
                fit: StackFit.expand,
                children: [
                  Image.file(
                    record.file!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Icon(
                      Icons.broken_image_outlined,
                      color: context.mutedColor(AppColors.textSecondary),
                    ),
                  ),
                ],
              )
            : Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: context.borderColor(const Color(0xFF3A596E)),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          icon,
                          color: context.mutedColor(AppColors.textSecondary),
                          size: item.type == EventItemType.audio ? 30 : 22,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: context.foregroundColor(Colors.white),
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
                          color: context.mutedColor(AppColors.textSecondary),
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
      if (record.scope != null && item.type != EventItemType.audio)
        Positioned(
          bottom: 6,
          right: 6,
          child: Material(
            color: Colors.black54,
            shape: const CircleBorder(),
            child: IconButton(
              tooltip: 'Edit',
              icon: const Icon(Icons.edit, color: Colors.white, size: 12),
              onPressed: () => _edit(record),
              visualDensity: VisualDensity.compact,
              constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
              padding: EdgeInsets.zero,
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
      groups.putIfAbsent(record.date, () => []).add(record);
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
              color: context.foregroundColor(Colors.white), fontSize: 20, fontWeight: FontWeight.w500,
            ))),
            if (widget.showCounts)
              Text('${groups[today]!.length} items', style: TextStyle(color: context.mutedColor(AppColors.textSecondary))),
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
                      color: context.foregroundColor(Colors.white),
                      fontSize: 20,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                if (widget.showCounts)
                  Text(
                    '${groups[date]!.length} items',
                    style: TextStyle(
                      color: context.mutedColor(AppColors.textSecondary),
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
                  color: context.mutedColor(AppColors.textSecondary),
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
              foregroundColor: context.mutedColor(AppColors.textSecondary),
            ),
          ),
      ],
    );
  }
}
