import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:softwarefornature/controllers/controllers.dart';

class TimePreset {
  const TimePreset._();

  static const String day = 'day';
  static const String week = 'week';
  static const String month = 'month';
  static const String year = 'year';
  static const String custom = 'custom';
}

class TimeTick {
  const TimeTick._();

  static const String hour = 'hour';
  static const String day = 'day';
  static const String month = 'month';
  static const String year = 'year';
}

class TickSet {
  const TickSet(this.timeTick, this.ticks);

  final String timeTick;
  final List<DateTime> ticks;
}

class TimeRangeSelector extends StatefulWidget {
  const TimeRangeSelector({
    super.key,
    required this.initialAnchor,
    required this.initialPreset,
    required this.onChange,
  });

  final DateTime initialAnchor;
  final String initialPreset;
  final void Function(DateTime anchor, String preset, DateTime? end) onChange;

  @override
  State<TimeRangeSelector> createState() => _TimeRangeSelectorState();
}

class _TimeRangeSelectorState extends State<TimeRangeSelector> {
  // link per preset button so the panel can be anchored beneath it.
  final Map<String, LayerLink> _links = {
    TimePreset.day: LayerLink(),
    TimePreset.week: LayerLink(),
    TimePreset.month: LayerLink(),
    TimePreset.year: LayerLink(),
    TimePreset.custom: LayerLink(),
  };

  final Map<String, GlobalKey> _buttonKeys = {
    TimePreset.day: GlobalKey(),
    TimePreset.week: GlobalKey(),
    TimePreset.month: GlobalKey(),
    TimePreset.year: GlobalKey(),
    TimePreset.custom: GlobalKey(),
  };

  OverlayEntry? _entry;
  String? _openPreset;
  bool _alignRight = false;

  @override
  void dispose() {
    _removePanel();
    super.dispose();
  }

  void _removePanel() {
    _entry?.remove();
    _entry = null;
    _openPreset = null;
  }

  void _togglePanel(String preset) {
    if (_openPreset == preset) {
      _removePanel();
      setState(() {});
      return;
    }

    _removePanel();
    widget.onChange(widget.initialAnchor, preset, null);

    //decide which way the panel should open
    _alignRight = false;
    final box =
        _buttonKeys[preset]?.currentContext?.findRenderObject() as RenderBox?;
    if (box != null && box.hasSize) {
      final buttonCenterX =
          box.localToGlobal(Offset.zero).dx + box.size.width / 2;
      final screenWidth = MediaQuery.of(context).size.width;
      _alignRight = buttonCenterX > screenWidth / 2;
    }

    _entry = OverlayEntry(builder: (context) => _buildPanel(preset));
    Overlay.of(context).insert(_entry!);
    _openPreset = preset;
    setState(() {});
  }

  void _commit(DateTime anchor, String preset, DateTime? end) {
    widget.onChange(anchor, preset, end);
    _removePanel();
    setState(() {});
  }

  Widget _buildPanel(String preset) {
    final link = _links[preset]!;

    Widget content;
    switch (preset) {
      case TimePreset.day:
        content = CalendarPanel(
          initialMonth: widget.initialAnchor,
          selected: widget.initialAnchor,
          preset: TimePreset.day,
          onPick: (date) => _commit(
            DateTime(date.year, date.month, date.day, widget.initialAnchor.hour,
                widget.initialAnchor.minute),
            TimePreset.day,
            null,
          ),
        );
        break;
      case TimePreset.week:
        content = CalendarPanel(
          initialMonth: widget.initialAnchor,
          selected: widget.initialAnchor,
          preset: TimePreset.week,
          onPick: (date) => _commit(
            DateTime(date.year, date.month, date.day, widget.initialAnchor.hour,
                widget.initialAnchor.minute),
            TimePreset.week,
            null,
          ),
        );
        break;
      case TimePreset.month:
        content = MonthPanel(
          initialYear: widget.initialAnchor.year,
          selected: widget.initialAnchor,
          onPick: (year, month) => _commit(
            DateTime(year, month, 1, widget.initialAnchor.hour,
                widget.initialAnchor.minute),
            TimePreset.month,
            null,
          ),
        );
        break;
      case TimePreset.year:
        content = YearPanel(
          selectedYear: widget.initialAnchor.year,
          onPick: (year) => _commit(
            DateTime(year, widget.initialAnchor.month, 1,
                widget.initialAnchor.hour, widget.initialAnchor.minute),
            TimePreset.year,
            null,
          ),
        );
        break;
      case TimePreset.custom:
      default:
        final range = rangeForPreset(widget.initialAnchor, widget.initialPreset);
        content = CustomRangePanel(
          initialStart: range.start,
          initialEnd: range.end,
          onCancel: () {
            _removePanel();
            setState(() {});
          },
          onConfirm: (start, end) => _commit(start, TimePreset.custom, end),
        );
        break;
    }

    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: () {
              _removePanel();
              setState(() {});
            },
          ),
        ),
        CompositedTransformFollower(
          link: link,
          showWhenUnlinked: false,
          targetAnchor:
              _alignRight ? Alignment.bottomRight : Alignment.bottomLeft,
          followerAnchor:
              _alignRight ? Alignment.topRight : Alignment.topLeft,
          offset: const Offset(0, 6),
          child: Align(
            alignment: _alignRight ? Alignment.topRight : Alignment.topLeft,
            child: _CaretContainer(
              alignRight: _alignRight,
              child: content,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        CompositedTransformTarget(
          key: _buttonKeys[TimePreset.day],
          link: _links[TimePreset.day]!,
          child: PresetButton(
            label: const Text('Day'),
            isSelected: widget.initialPreset == TimePreset.day,
            onPressed: () => _togglePanel(TimePreset.day),
          ),
        ),
        CompositedTransformTarget(
          key: _buttonKeys[TimePreset.week],
          link: _links[TimePreset.week]!,
          child: PresetButton(
            label: const Text('Week'),
            isSelected: widget.initialPreset == TimePreset.week,
            onPressed: () => _togglePanel(TimePreset.week),
          ),
        ),
        CompositedTransformTarget(
          key: _buttonKeys[TimePreset.month],
          link: _links[TimePreset.month]!,
          child: PresetButton(
            label: const Text('Month'),
            isSelected: widget.initialPreset == TimePreset.month,
            onPressed: () => _togglePanel(TimePreset.month),
          ),
        ),
        CompositedTransformTarget(
          key: _buttonKeys[TimePreset.year],
          link: _links[TimePreset.year]!,
          child: PresetButton(
            label: const Text('Year'),
            isSelected: widget.initialPreset == TimePreset.year,
            onPressed: () => _togglePanel(TimePreset.year),
          ),
        ),
        CompositedTransformTarget(
          key: _buttonKeys[TimePreset.custom],
          link: _links[TimePreset.custom]!,
          child: PresetButton(
            label: const Icon(Icons.date_range),
            isSelected: widget.initialPreset == TimePreset.custom,
            onPressed: () => _togglePanel(TimePreset.custom),
          ),
        ),
      ],
    );
  }
}

class PresetButton extends StatelessWidget {
  const PresetButton({
    super.key,
    required this.label,
    required this.onPressed,
    required this.isSelected,
  });

  final Widget label;
  final VoidCallback onPressed;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        backgroundColor: isSelected
            ? Theme.of(context).colorScheme.primaryContainer
            : null,
      ),
      child: label,
    );
  }
}

class _CaretContainer extends StatelessWidget {
  const _CaretContainer({required this.child, this.alignRight = false});

  final Widget child;
  final bool alignRight;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment:
            alignRight ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Padding(
            padding: alignRight
                ? const EdgeInsets.only(right: 24)
                : const EdgeInsets.only(left: 24),
            child: const CustomPaint(
              size: Size(20, 10),
              painter: _CaretPainter(),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: Colors.grey),
              borderRadius: BorderRadius.circular(4),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x22000000),
                  blurRadius: 12,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: child,
          ),
        ],
      ),
    );
  }
}

class _CaretPainter extends CustomPainter {
  const _CaretPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    final stroke = Paint()
      ..color = Colors.grey
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    final path = Path()
      ..moveTo(0, size.height)
      ..lineTo(size.width / 2, 0)
      ..lineTo(size.width, size.height);

    canvas.drawPath(path, fill);
    canvas.drawPath(path, stroke);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _NavHeader extends StatelessWidget {
  const _NavHeader({
    required this.title,
    required this.onPrev,
    required this.onNext,
  });

  final String title;
  final VoidCallback onPrev;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        IconButton(
          onPressed: onPrev,
          icon: const Icon(Icons.chevron_left, color: Colors.black),
          splashRadius: 18,
        ),
        Text(
          title,
          style: const TextStyle(
            color: Colors.black,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        IconButton(
          onPressed: onNext,
          icon: const Icon(Icons.chevron_right, color: Colors.black),
          splashRadius: 18,
        ),
      ],
    );
  }
}

class CalendarPanel extends StatefulWidget {
  const CalendarPanel({
    super.key,
    required this.initialMonth,
    required this.selected,
    required this.preset,
    required this.onPick,
  });

  final DateTime initialMonth;
  final DateTime selected;
  final String preset; // day or week
  final ValueChanged<DateTime> onPick;

  @override
  State<CalendarPanel> createState() => _CalendarPanelState();
}

class _CalendarPanelState extends State<CalendarPanel> {
  late DateTime _visibleMonth =
      DateTime(widget.initialMonth.year, widget.initialMonth.month);

  static const _months = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];
  static const _weekdays = ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'];

  DateTimeRange? get _weekHighlight {
    if (widget.preset != TimePreset.week) return null;
    return rangeForPreset(widget.selected, TimePreset.week);
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  bool _inWeek(DateTime day) {
    final range = _weekHighlight;
    if (range == null) return false;
    final d = DateTime(day.year, day.month, day.day);
    return !d.isBefore(range.start) && d.isBefore(range.end);
  }

  @override
  Widget build(BuildContext context) {
    final firstDay = DateTime(_visibleMonth.year, _visibleMonth.month, 1);
    final daysInMonth =
        DateTime(_visibleMonth.year, _visibleMonth.month + 1, 0).day;
    final leadingBlanks = firstDay.weekday - 1; // Monday-first grid

    final cells = <Widget>[];
    for (var i = 0; i < leadingBlanks; i++) {
      cells.add(const SizedBox.shrink());
    }
    for (var day = 1; day <= daysInMonth; day++) {
      final date = DateTime(_visibleMonth.year, _visibleMonth.month, day);
      final isSelected = _isSameDay(date, widget.selected);
      final inWeek = _inWeek(date);

      Color? bg;
      Color fg = Colors.black;
      if (isSelected) {
        bg = Colors.blue;
        fg = Colors.white;
      } else if (inWeek) {
        bg = Colors.lightBlue;
      }

      cells.add(
        _GridCell(
          onTap: () => widget.onPick(date),
          background: bg,
          child: Text(
            '$day',
            style: TextStyle(color: fg, fontSize: 13),
          ),
        ),
      );
    }

    return Container(
      width: 260,
      padding: const EdgeInsets.all(12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _NavHeader(
            title: '${_months[_visibleMonth.month - 1]} ${_visibleMonth.year}',
            onPrev: () => setState(() {
              _visibleMonth =
                  DateTime(_visibleMonth.year, _visibleMonth.month - 1);
            }),
            onNext: () => setState(() {
              _visibleMonth =
                  DateTime(_visibleMonth.year, _visibleMonth.month + 1);
            }),
          ),
          const SizedBox(height: 8),
          Row(
            children: _weekdays
                .map((d) => Expanded(
                      child: Center(
                        child: Text(
                          d,
                          style: const TextStyle(
                            color: Colors.grey,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ))
                .toList(),
          ),
          const SizedBox(height: 4),
          GridView.count(
            crossAxisCount: 7,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 1,
            children: cells,
          ),
        ],
      ),
    );
  }
}

class MonthPanel extends StatefulWidget {
  const MonthPanel({
    super.key,
    required this.initialYear,
    required this.selected,
    required this.onPick,
  });

  final int initialYear;
  final DateTime selected;
  final void Function(int year, int month) onPick;

  @override
  State<MonthPanel> createState() => _MonthPanelState();
}

class _MonthPanelState extends State<MonthPanel> {
  late int _year = widget.initialYear;

  static const _shortMonths = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 260,
      padding: const EdgeInsets.all(12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _NavHeader(
            title: '$_year',
            onPrev: () => setState(() => _year--),
            onNext: () => setState(() => _year++),
          ),
          const SizedBox(height: 8),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 1.8,
            children: List.generate(12, (i) {
              final month = i + 1;
              final isSelected =
                  widget.selected.year == _year && widget.selected.month == month;
              return _GridCell(
                onTap: () => widget.onPick(_year, month),
                background: isSelected ? Colors.lightBlue : null,
                child: Text(
                  _shortMonths[i],
                  style: TextStyle(
                    color: Colors.black,
                    fontSize: 14,
                    fontWeight:
                        isSelected ? FontWeight.w700 : FontWeight.w400,
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}

class YearPanel extends StatefulWidget {
  const YearPanel({
    super.key,
    required this.selectedYear,
    required this.onPick,
  });

  final int selectedYear;
  final ValueChanged<int> onPick;

  @override
  State<YearPanel> createState() => _YearPanelState();
}

class _YearPanelState extends State<YearPanel> {
  late int _startYear = widget.selectedYear - 5;

  @override
  Widget build(BuildContext context) {
    final years = List.generate(12, (i) => _startYear + i);
    return Container(
      width: 260,
      padding: const EdgeInsets.all(12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _NavHeader(
            title: '$_startYear - ${_startYear + 11}',
            onPrev: () => setState(() => _startYear -= 12),
            onNext: () => setState(() => _startYear += 12),
          ),
          const SizedBox(height: 8),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 1.8,
            children: years.map((year) {
              final isSelected = year == widget.selectedYear;
              return _GridCell(
                onTap: () => widget.onPick(year),
                child: Text(
                  '$year',
                  style: TextStyle(
                    color: isSelected ? Colors.red : Colors.black,
                    fontSize: 14,
                    fontWeight:
                        isSelected ? FontWeight.w700 : FontWeight.w400,
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class CustomRangePanel extends StatefulWidget {
  const CustomRangePanel({
    super.key,
    required this.initialStart,
    required this.initialEnd,
    required this.onCancel,
    required this.onConfirm,
  });

  final DateTime initialStart;
  final DateTime initialEnd;
  final VoidCallback onCancel;
  final void Function(DateTime start, DateTime end) onConfirm;

  @override
  State<CustomRangePanel> createState() => _CustomRangePanelState();
}

enum _EditTarget { start, end }

class _CustomRangePanelState extends State<CustomRangePanel> {
  late DateTime _start = widget.initialStart;
  late DateTime _end = widget.initialEnd;
  _EditTarget _editing = _EditTarget.start;

  String _fmtDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}-${d.month.toString().padLeft(2, '0')}-${d.year}';

  String _fmtTime(DateTime d) =>
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  DateTime get _editingDate => _editing == _EditTarget.start ? _start : _end;

  void _applyDate(DateTime picked) {
    setState(() {
      if (_editing == _EditTarget.start) {
        _start =
            DateTime(picked.year, picked.month, picked.day, _start.hour, _start.minute);
      } else {
        _end =
            DateTime(picked.year, picked.month, picked.day, _end.hour, _end.minute);
      }
    });
  }

  void _applyTime(int hour, int minute) {
    setState(() {
      if (_editing == _EditTarget.start) {
        _start = DateTime(_start.year, _start.month, _start.day, hour, minute);
      } else {
        _end = DateTime(_end.year, _end.month, _end.day, hour, minute);
      }
    });
  }

  void _handleConfirm() {
    if (_start.isAfter(_end)) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('The start date must be before the end date.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      return;
    }
    widget.onConfirm(_start, _end);
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 240,
          padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _rangeRow(
                  label: 'Start',
                  date: _start,
                  isActive: _editing == _EditTarget.start,
                  onSelect: () => setState(() => _editing = _EditTarget.start),
                ),
                const SizedBox(height: 12),
                _rangeRow(
                  label: 'End',
                  date: _end,
                  isActive: _editing == _EditTarget.end,
                  onSelect: () => setState(() => _editing = _EditTarget.end),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: widget.onCancel,
                      style: TextButton.styleFrom(
                        backgroundColor: Colors.black,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 10),
                      ),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: _handleConfirm,
                      style: TextButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 10),
                      ),
                      child: const Text('Confirm'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          DecoratedBox(
            decoration: const BoxDecoration(
              border: Border(left: BorderSide(color: Colors.grey)),
            ),
            child: CalendarPanel(
              key: ValueKey(_editing),
              initialMonth: _editingDate,
              selected: _editingDate,
              preset: TimePreset.day,
              onPick: _applyDate,
            ),
          ),
        ],
      );
  }

  Widget _rangeRow({
    required String label,
    required DateTime date,
    required bool isActive,
    required VoidCallback onSelect,
  }) {
    return GestureDetector(
      onTap: onSelect,
      behavior: HitTestBehavior.opaque,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.black,
              fontSize: 16,
              fontWeight: FontWeight.w700,
              decoration: isActive ? TextDecoration.underline : null,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              _TimeField(
                value: _fmtTime(date),
                onChanged: _applyTime,
                initialHour: date.hour,
                initialMinute: date.minute,
              ),
              const SizedBox(width: 8),
              _FieldChip(text: _fmtDate(date)),
            ],
          ),
        ],
      ),
    );
  }
}

class _FieldChip extends StatelessWidget {
  const _FieldChip({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.teal,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        text,
        style: const TextStyle(color: Colors.white, fontSize: 13),
      ),
    );
  }
}

class _TimeField extends StatelessWidget {
  const _TimeField({
    required this.value,
    required this.onChanged,
    required this.initialHour,
    required this.initialMinute,
  });

  final String value;
  final void Function(int hour, int minute) onChanged;
  final int initialHour;
  final int initialMinute;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.teal,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _NumberDropdown(
            count: 24,
            value: initialHour,
            onChanged: (h) => onChanged(h, initialMinute),
          ),
          const Text(':', style: TextStyle(color: Colors.white)),
          _NumberDropdown(
            count: 60,
            value: initialMinute,
            onChanged: (m) => onChanged(initialHour, m),
          ),
        ],
      ),
    );
  }
}

class _NumberDropdown extends StatefulWidget {
  const _NumberDropdown({
    required this.count,
    required this.value,
    required this.onChanged,
  });

  final int count;
  final int value;
  final ValueChanged<int> onChanged;

  @override
  State<_NumberDropdown> createState() => _NumberDropdownState();
}

class _NumberDropdownState extends State<_NumberDropdown> {
  final LayerLink _link = LayerLink();
  OverlayEntry? _menu;

  @override
  void dispose() {
    _closeMenu();
    super.dispose();
  }

  void _closeMenu() {
    _menu?.remove();
    _menu = null;
  }

  void _toggleMenu() {
    if (_menu != null) {
      _closeMenu();
      setState(() {});
      return;
    }
    _menu = OverlayEntry(builder: (context) => _buildMenu());
    Overlay.of(context).insert(_menu!);
    setState(() {});
  }

  Widget _buildMenu() {
    const itemHeight = 32.0;
    final initialOffset =
        (widget.value * itemHeight - 90).clamp(0.0, double.infinity);
    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: () {
              _closeMenu();
              setState(() {});
            },
          ),
        ),
        CompositedTransformFollower(
          link: _link,
          showWhenUnlinked: false,
          targetAnchor: Alignment.bottomLeft,
          followerAnchor: Alignment.topLeft,
          offset: const Offset(0, 4),
          child: Material(
            color: Colors.teal,
            borderRadius: BorderRadius.circular(8),
            elevation: 4,
            child: SizedBox(
              width: 52,
              height: 200,
              child: ListView.builder(
                controller: ScrollController(initialScrollOffset: initialOffset),
                padding: EdgeInsets.zero,
                itemCount: widget.count,
                itemExtent: itemHeight,
                itemBuilder: (context, i) {
                  final selected = i == widget.value;
                  return InkWell(
                    onTap: () {
                      widget.onChanged(i);
                      _closeMenu();
                      setState(() {});
                    },
                    child: Container(
                      alignment: Alignment.center,
                      color: selected ? const Color(0x2EFFFFFF) : null,
                      child: Text(
                        i.toString().padLeft(2, '0'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return CompositedTransformTarget(
      link: _link,
      child: InkWell(
        onTap: _toggleMenu,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          child: Text(
            widget.value.toString().padLeft(2, '0'),
            style: const TextStyle(color: Colors.white, fontSize: 13),
          ),
        ),
      ),
    );
  }
}

class _GridCell extends StatelessWidget {
  const _GridCell({
    required this.child,
    required this.onTap,
    this.background,
  });

  final Widget child;
  final VoidCallback onTap;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(2),
      child: Material(
        color: background ?? Colors.transparent,
        borderRadius: BorderRadius.circular(4),
        child: InkWell(
          borderRadius: BorderRadius.circular(4),
          onTap: onTap,
          child: Center(child: child),
        ),
      ),
    );
  }
}

DateTimeRange rangeForPreset(DateTime date, String preset, {DateTime? end}) {
  final dayStart = DateTime(date.year, date.month, date.day);

  if (preset == TimePreset.day) {
    return DateTimeRange(
      start: dayStart,
      end: dayStart.add(const Duration(days: 1)),
    );
  }

  if (preset == TimePreset.week) {
    final weekStart = dayStart.subtract(Duration(days: dayStart.weekday - 1));
    return DateTimeRange(
      start: weekStart,
      end: weekStart.add(const Duration(days: 7)),
    );
  }

  if (preset == TimePreset.month) {
    final monthStart = DateTime(date.year, date.month, 1);
    final nextMonth = DateTime(date.year, date.month + 1, 1);
    return DateTimeRange(start: monthStart, end: nextMonth);
  }

  if (preset == TimePreset.year) {
    final yearStart = DateTime(date.year, 1, 1);
    final nextYear = DateTime(date.year + 1, 1, 1);
    return DateTimeRange(start: yearStart, end: nextYear);
  }

  if (preset == TimePreset.custom) {
    return DateTimeRange(start: date, end: end ?? date);
  }

  throw ArgumentError('Unsupported preset: $preset');
}

void applyPreset(
  MainController controller,
  DateTime anchor,
  String preset,
  DateTime? end,
) {
  final range = rangeForPreset(anchor, preset, end: end);
  controller.updateBaseTimeView(range);
  controller.updateCurrentTimeView(range);
}

String guessPreset(DateTimeRange range) {
  final duration = range.duration;
  if (duration.inDays == 365) {
    return TimePreset.year;
  }
  if (duration.inDays == 28) {
    return TimePreset.month;
  }
  if (duration.inDays == 7) {
    return TimePreset.week;
  }
  if (duration.inDays == 1) {
    return TimePreset.day;
  }
  return TimePreset.custom;
}

String formatTick(DateTime value, String timeTick) {
  if (timeTick == TimeTick.hour) {
    return value.hour.toString().padLeft(2, '0');
  }
  if (timeTick == TimeTick.day) {
    final day = value.day.toString().padLeft(2, '0');
    final month = value.month.toString().padLeft(2, '0');
    return '$day-$month';
  }
  if (timeTick == TimeTick.month) {
    final month = value.month.toString().padLeft(2, '0');
    return '$month-${value.year}';
  }
  return value.year.toString();
}

TickSet buildTimeTicks(DateTimeRange range) {
  final duration = range.duration;
  final ticks = <DateTime>[];

  if (duration.inHours <= 48) {
    var tick = DateTime(
      range.start.year,
      range.start.month,
      range.start.day,
      range.start.hour,
    );

    if (tick.isBefore(range.start)) {
      tick = tick.add(const Duration(hours: 1));
    }

    while (tick.isBefore(range.end)) {
      ticks.add(tick);
      tick = tick.add(const Duration(hours: 1));
    }

    if (ticks.isEmpty) {
      ticks.add(range.start);
    }

    return TickSet(TimeTick.hour, ticks);
  }

  if (duration.inDays <= 14) {
    var tick = DateTime(range.start.year, range.start.month, range.start.day);

    if (tick.isBefore(range.start)) {
      tick = tick.add(const Duration(days: 1));
    }

    while (tick.isBefore(range.end)) {
      ticks.add(tick);
      tick = tick.add(const Duration(days: 1));
    }

    if (ticks.isEmpty) {
      ticks.add(range.start);
    }

    return TickSet(TimeTick.day, ticks);
  }

  if (duration.inDays <= 120) {
    var tick = DateTime(range.start.year, range.start.month, range.start.day);
    while (tick.weekday != DateTime.monday) {
      tick = tick.subtract(const Duration(days: 1));
    }

    if (tick.isBefore(range.start)) {
      tick = tick.add(const Duration(days: 7));
    }

    while (tick.isBefore(range.end)) {
      ticks.add(tick);
      tick = tick.add(const Duration(days: 7));
    }

    if (ticks.isEmpty) {
      ticks.add(range.start);
    }

    return TickSet(TimeTick.day, ticks);
  }

  if (duration.inDays <= 730) {
    var tick = DateTime(range.start.year, range.start.month, 1);
    if (tick.isBefore(range.start)) {
      tick = DateTime(range.start.year, range.start.month + 1, 1);
    }

    while (tick.isBefore(range.end)) {
      ticks.add(tick);
      tick = DateTime(tick.year, tick.month + 1, 1);
    }

    if (ticks.isEmpty) {
      ticks.add(range.start);
    }

    return TickSet(TimeTick.month, ticks);
  }

  var tick = DateTime(range.start.year, 1, 1);
  if (tick.isBefore(range.start)) {
    tick = DateTime(range.start.year + 1, 1, 1);
  }

  while (tick.isBefore(range.end)) {
    ticks.add(tick);
    tick = DateTime(tick.year + 1, 1, 1);
  }

  if (ticks.isEmpty) {
    ticks.add(range.start);
  }

  return TickSet(TimeTick.year, ticks);
}

DateTime addMonths(DateTime value, int months) {
  final nextMonthIndex = value.month - 1 + months;
  final year = value.year + (nextMonthIndex ~/ 12);
  final month = (nextMonthIndex % 12) + 1;
  final lastDayOfMonth = DateTime(year, month + 1, 0).day;
  final day = math.min(value.day, lastDayOfMonth);

  return DateTime(year, month, day, value.hour, value.minute, value.second);
}

void shiftTimeViewByPreset(
  MainController controller,
  String preset,
  int direction,
) {
  final start = controller.baseTimeView.start;
  final end = controller.baseTimeView.end;
  DateTime nextStart;
  DateTime nextEnd;

  if (preset == TimePreset.day || preset == TimePreset.custom) {
    nextStart = start.add(Duration(days: direction));
    nextEnd = end.add(Duration(days: direction));
  } else if (preset == TimePreset.week) {
    nextStart = start.add(Duration(days: 7 * direction));
    nextEnd = end.add(Duration(days: 7 * direction));
  } else if (preset == TimePreset.month) {
    nextStart = addMonths(start, direction);
    nextEnd = addMonths(end, direction);
  } else {
    nextStart = addMonths(start, 12 * direction);
    nextEnd = addMonths(end, 12 * direction);
  }

  controller.updateBaseTimeView(DateTimeRange(start: nextStart, end: nextEnd));
}
