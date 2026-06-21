import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/controllers.dart';
import '../models/event.dart';
import '../utilities/app_colors.dart';
import 'event_export.dart';
import 'side_sheet/side_sheet.dart';

const _kSheetWidth = 420.0;
const _kAccent = Color(0xFF2F5F7C);
const _kCancel = Color(0xFF1F2937);
const _kExport = Color(0xFF22A447);

void showExportEventsSideSheet(BuildContext context) {
  showSideSheet(context, const _ExportEventsSideSheet());
}

class _ExportEventsSideSheet extends StatefulWidget {
  const _ExportEventsSideSheet();

  @override
  State<_ExportEventsSideSheet> createState() => _ExportEventsSideSheetState();
}

class _ExportEventsSideSheetState extends State<_ExportEventsSideSheet> {
  // Defaults mirror the design: dates, text and comments pre-selected.
  final Set<String> _fields = {
    EventField.title,
    EventField.description,
    EventField.startDate,
    EventField.endDate,
    EventField.comments,
  };
  String _format = ExportFormat.json;
  bool _busy = false;

  void _toggleField(String field) {
    setState(() {
      if (!_fields.remove(field)) _fields.add(field);
    });
  }

  Future<void> _export(List<Event> events) async {
    if (events.isEmpty || _fields.isEmpty) return;

    final controller = context.read<MainController>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    setState(() => _busy = true);
    final Uint8List bytes;
    try {
      bytes = await EventExporter.build(
        events: events,
        fields: _fields,
        format: _format,
        controller: controller,
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      messenger.showSnackBar(
        SnackBar(content: Text('Could not export events: $error')),
      );
      return;
    }

    if (!mounted) return;
    setState(() => _busy = false);
    // Close the sheet before the native Save As dialog so it can't get stuck
    // behind it when the user cancels.
    navigator.pop();

    try {
      final savedPath = await EventExporter.save(bytes: bytes, format: _format);
      final cancelled = savedPath == null || savedPath.isEmpty;
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            cancelled ? 'Export cancelled' : 'Exported ${events.length} event(s)',
          ),
        ),
      );
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text('Could not export events: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<MainController>(
      builder: (context, controller, _) {
        final events = controller.selectedEvents;
        return SideSheetScaffold(
          width: _kSheetWidth,
          header: SheetHeader(
            title: 'Export events',
            icon: Icons.ios_share,
            onClose: () => Navigator.of(context).pop(),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${events.length} event(s) selected',
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.sheetMuted,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const _SectionLabel('Events selected:'),
                      const SizedBox(height: 10),
                      if (events.isEmpty)
                        const Text(
                          'No events selected.',
                          style: TextStyle(
                            color: AppColors.sheetMuted,
                            fontSize: 13,
                          ),
                        )
                      else
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final event in events)
                              _EventChip(
                                label: event.title,
                                color: controller.getGroupForEvent(event)?.color ??
                                    AppColors.sheetMuted,
                                onRemove: () =>
                                    controller.toggleSelectedEvents(event),
                              ),
                          ],
                        ),
                      const SizedBox(height: 28),
                      const _SectionLabel(
                          'Select the event properties you want to include:'),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          for (final field in EventField.values)
                            _ToggleButton(
                              label: EventField.labelOf(field),
                              selected: _fields.contains(field),
                              onTap: () => _toggleField(field),
                            ),
                        ],
                      ),
                      const SizedBox(height: 28),
                      const _SectionLabel('Select the file format:'),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          for (final format in ExportFormat.values) ...[
                            Expanded(
                              child: _ToggleButton(
                                label: ExportFormat.labelOf(format),
                                selected: _format == format,
                                onTap: () => setState(() => _format = format),
                              ),
                            ),
                            if (format != ExportFormat.values.last)
                              const SizedBox(width: 12),
                          ],
                        ],
                      ),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    const Spacer(),
                    _FooterButton(
                      label: 'Cancel',
                      color: _kCancel,
                      onTap: _busy ? null : () => Navigator.of(context).pop(),
                    ),
                    const SizedBox(width: 12),
                    _FooterButton(
                      label: 'Export',
                      color: _kExport,
                      busy: _busy,
                      onTap: (events.isEmpty || _fields.isEmpty || _busy)
                          ? null
                          : () => _export(List<Event>.from(events)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: AppColors.sheetTitle,
      ),
    );
  }
}

class _EventChip extends StatelessWidget {
  const _EventChip({
    required this.label,
    required this.color,
    required this.onRemove,
  });

  final String label;
  final Color color;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 6),
          GestureDetector(
            onTap: onRemove,
            child: const Icon(Icons.close, size: 16, color: Colors.white),
          ),
        ],
      ),
    );
  }
}

class _ToggleButton extends StatelessWidget {
  const _ToggleButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        decoration: BoxDecoration(
          color: selected ? _kAccent : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected ? _kAccent : AppColors.panelBorder,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : AppColors.sheetText,
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
      ),
    );
  }
}

class _FooterButton extends StatelessWidget {
  const _FooterButton({
    required this.label,
    required this.color,
    required this.onTap,
    this.busy = false,
  });

  final String label;
  final Color color;
  final VoidCallback? onTap;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: onTap,
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        disabledBackgroundColor: color.withValues(alpha: 0.5),
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      child: busy
          ? const SizedBox(
              width: 18,
              height: 18,
              child:
                  CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
            )
          : Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
    );
  }
}
