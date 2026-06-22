import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../controllers/controllers.dart';
import '../models/models.dart';
import '../utilities/app_colors.dart';

/// Below this width the filters appear as a bottom sheet instead of a centered
/// dialog, so they behave like a drawer on phones. Matches the side-sheet and
/// timeline breakpoint.
const double _kCompactBreakpoint = 600;

/// Opens the event filters; Confirm applies the chosen filters. On phones it
/// slides up from the bottom as a sheet, on wider screens it is a centered
/// dialog.
Future<void> showFilterDialog(BuildContext context) {
  final controller = context.read<MainController>();
  if (MediaQuery.of(context).size.width < _kCompactBreakpoint) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      barrierColor: Colors.black26,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetContext) {
        // Lift above the keyboard and cap the height so it never fully covers
        // the screen.
        final media = MediaQuery.of(sheetContext);
        return Padding(
          padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: media.size.height * 0.92),
            child: _FilterDialog(controller: controller, asBottomSheet: true),
          ),
        );
      },
    );
  }
  return showDialog<void>(
    context: context,
    barrierColor: Colors.black26,
    builder: (_) => _FilterDialog(controller: controller),
  );
}

class _FilterDialog extends StatefulWidget {
  const _FilterDialog({required this.controller, this.asBottomSheet = false});

  final MainController controller;

  /// When true the content is rendered bare (for [showModalBottomSheet]);
  /// otherwise it is wrapped in a centered [Dialog].
  final bool asBottomSheet;

  @override
  State<_FilterDialog> createState() => _FilterDialogState();
}

class _FilterDialogState extends State<_FilterDialog> {
  late final TextEditingController _minController;
  late final TextEditingController _maxController;
  late Set<int> _groupIds;
  late Set<int> _tagIds;
  String? _durationError;

  @override
  void initState() {
    super.initState();
    final c = widget.controller;
    _minController = TextEditingController(text: _format(c.filterMinDuration));
    _maxController = TextEditingController(text: _format(c.filterMaxDuration));
    _groupIds = {...c.filterGroupIds};
    _tagIds = {...c.filterTagIds};
  }

  @override
  void dispose() {
    _minController.dispose();
    _maxController.dispose();
    super.dispose();
  }

  static String _format(Duration? d) {
    if (d == null) return '';
    final hours = d.inHours.toString().padLeft(2, '0');
    final minutes = (d.inMinutes % 60).toString().padLeft(2, '0');
    return '$hours:$minutes';
  }

  static Duration? _parse(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return null;
    final parts = text.split(':');
    final hours = int.tryParse(parts[0]) ?? 0;
    var minutes = parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0;
    if (minutes > 59) minutes = 59;
    return Duration(hours: hours, minutes: minutes);
  }

  void _reset() {
    setState(() {
      _minController.text = '';
      _maxController.text = '';
      _groupIds = {};
      _tagIds = {};
      _durationError = null;
    });
  }

  void _confirm() {
    final min = _parse(_minController.text);
    final max = _parse(_maxController.text);
    if (min != null && max != null && min > max) {
      setState(() {
        _durationError =
            'The start of the range must not be later than the end.';
      });
      return;
    }
    widget.controller.applyFilters(
      minDuration: min,
      maxDuration: max,
      groupIds: _groupIds,
      tagIds: _tagIds,
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.asBottomSheet) {
      // Bottom sheet: stack the rows and let the content drive the height.
      return SafeArea(
        top: false,
        child: SingleChildScrollView(child: _content(narrow: true)),
      );
    }

    // Below the compact breakpoint there isn't room for the label column or the
    // side-by-side duration fields, so stack the rows vertically instead.
    final narrow = MediaQuery.of(context).size.width < _kCompactBreakpoint;
    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: SingleChildScrollView(child: _content(narrow: narrow)),
      ),
    );
  }

  Widget _content({required bool narrow}) {
    final groups = widget.controller.groups;
    final tags = widget.controller.tags;

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _header(),
          const SizedBox(height: 4),
          const Divider(),
          const SizedBox(height: 16),
          _durationRow(narrow),
          const SizedBox(height: 20),
          _FilterRow(
            label: 'Group selection:',
            stacked: narrow,
            child: groups.isEmpty
                ? const _EmptyHint('No groups')
                : Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final group in groups)
                        _GroupChip(
                          group: group,
                          selected: _groupIds.contains(group.id),
                          onTap: () => setState(() => _toggle(
                                _groupIds,
                                group.id,
                              )),
                        ),
                    ],
                  ),
          ),
          const SizedBox(height: 20),
          _FilterRow(
            label: 'Tag type selection:',
            stacked: narrow,
            child: tags.isEmpty
                ? const _EmptyHint('No tags')
                : Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final tag in tags)
                        _TagChip(
                          tag: tag,
                          selected: _tagIds.contains(tag.id),
                          onTap: () => setState(() => _toggle(
                                _tagIds,
                                tag.id,
                              )),
                        ),
                    ],
                  ),
          ),
          const SizedBox(height: 24),
          _footer(),
        ],
      ),
    );
  }

  void _toggle(Set<int> set, int id) {
    if (!set.remove(id)) set.add(id);
  }

  Widget _header() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: const [
        Text(
          'Filters',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: AppColors.sheetTitle,
          ),
        ),
        SizedBox(width: 8),
        Expanded(
          child: Text(
            '(shows events that fit the conditions of all the filters)',
            style: TextStyle(fontSize: 13, color: AppColors.sheetMuted),
          ),
        ),
      ],
    );
  }

  Widget _durationRow(bool narrow) {
    return _FilterRow(
      label: 'Duration range:',
      stacked: narrow,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            runSpacing: 10,
            children: [
              const Text('Between',
                  style: TextStyle(color: AppColors.sheetText)),
              _DurationField(
                controller: _minController,
                onChanged: _clearDurationError,
              ),
              const Text('and', style: TextStyle(color: AppColors.sheetText)),
              _DurationField(
                controller: _maxController,
                onChanged: _clearDurationError,
              ),
            ],
          ),
          if (_durationError != null) ...[
            const SizedBox(height: 6),
            Text(
              _durationError!,
              style: const TextStyle(color: Color(0xFFD64545), fontSize: 13),
            ),
          ],
        ],
      ),
    );
  }

  void _clearDurationError() {
    if (_durationError != null) setState(() => _durationError = null);
  }

  Widget _footer() {
    final reset = _FilterButton(
      label: 'Reset',
      color: const Color(0xFFE07B39),
      onTap: _reset,
    );
    final cancel = _FilterButton(
      label: 'Cancel',
      color: const Color(0xFF1F2937),
      onTap: () => Navigator.of(context).pop(),
    );
    final confirm = _FilterButton(
      label: 'Confirm',
      color: const Color(0xFF22A447),
      onTap: _confirm,
    );

    // Reset stays on the left; Cancel/Confirm group on the right and wrap to a
    // new line together if the row can't fit them.
    return Row(
      children: [
        reset,
        const SizedBox(width: 10),
        Expanded(
          child: Wrap(
            alignment: WrapAlignment.end,
            spacing: 10,
            runSpacing: 10,
            children: [cancel, confirm],
          ),
        ),
      ],
    );
  }
}

class _FilterRow extends StatelessWidget {
  const _FilterRow({
    required this.label,
    required this.child,
    this.stacked = false,
  });

  final String label;
  final Widget child;

  /// When true the label sits above the content instead of in a fixed-width
  /// left column, so narrow screens don't overflow horizontally.
  final bool stacked;

  Widget _label() {
    return Text(
      label,
      style: const TextStyle(
        fontWeight: FontWeight.bold,
        color: AppColors.sheetTitle,
        fontSize: 15,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (stacked) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label(),
          const SizedBox(height: 8),
          child,
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 150,
          child: Padding(
            padding: const EdgeInsets.only(top: 6),
            child: _label(),
          ),
        ),
        Expanded(child: child),
      ],
    );
  }
}

class _DurationField extends StatelessWidget {
  const _DurationField({required this.controller, this.onChanged});

  final TextEditingController controller;
  final VoidCallback? onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 96,
      child: TextField(
        controller: controller,
        textAlign: TextAlign.center,
        keyboardType: TextInputType.number,
        maxLength: 5,
        onChanged: onChanged == null ? null : (_) => onChanged!(),
        inputFormatters: const [_HhmmInputFormatter()],
        style: const TextStyle(
          color: Colors.white,
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
        decoration: InputDecoration(
          counterText: '',
          isDense: true,
          hintText: 'HH:MM',
          hintStyle: const TextStyle(color: Color(0xFF9DB8C9)),
          filled: true,
          fillColor: const Color(0xFF34607D),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }
}

/// Forces input into a strict `HH:MM` shape: digits only, an auto-inserted
/// colon after the hours, and minutes capped at 59.
class _HhmmInputFormatter extends TextInputFormatter {
  const _HhmmInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length > 4) digits = digits.substring(0, 4);

    String formatted;
    if (digits.length <= 2) {
      formatted = digits;
    } else if (digits.length == 3) {
      formatted = '${digits.substring(0, 2)}:${digits.substring(2)}';
    } else {
      final hh = digits.substring(0, 2);
      var minutes = int.parse(digits.substring(2));
      if (minutes > 59) minutes = 59;
      formatted = '$hh:${minutes.toString().padLeft(2, '0')}';
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

class _GroupChip extends StatelessWidget {
  const _GroupChip({
    required this.group,
    required this.selected,
    required this.onTap,
  });

  final Group group;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? group.color : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected ? group.color : AppColors.panelBorder,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              group.name,
              style: TextStyle(
                color: selected ? Colors.white : AppColors.sheetText,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
            const SizedBox(width: 6),
            Icon(
              selected ? Icons.close : Icons.add,
              size: 16,
              color: selected ? Colors.black : AppColors.sheetMuted,
            ),
          ],
        ),
      ),
    );
  }
}

class _TagChip extends StatelessWidget {
  const _TagChip({
    required this.tag,
    required this.selected,
    required this.onTap,
  });

  final Tag tag;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? Colors.white : AppColors.sheetChipBg,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected ? AppColors.sheetTitle : AppColors.sheetBorder,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '"${tag.name}"',
              style: TextStyle(
                color: selected ? AppColors.sheetTitle : AppColors.sheetMuted,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
            const SizedBox(width: 6),
            Icon(
              selected ? Icons.close : Icons.add,
              size: 16,
              color: selected ? Colors.black : AppColors.sheetMuted,
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterButton extends StatelessWidget {
  const _FilterButton({
    required this.label,
    required this.color,
    required this.onTap,
  });

  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: onTap,
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
      child: Text(
        label,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _EmptyHint extends StatelessWidget {
  const _EmptyHint(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text(
        text,
        style: const TextStyle(color: AppColors.sheetMuted, fontSize: 13),
      ),
    );
  }
}
