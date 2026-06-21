import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:board_datetime_picker/board_datetime_picker.dart';
import 'package:softwarefornature/controllers/controllers.dart';

const _boardPickerOptions = BoardDateTimeOptions(
  activeColor: Color(0xFF8B5CF6),
  activeTextColor: Colors.white,
  useAmpm: false,
);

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

class TimeRangeSelector extends StatelessWidget {
  const TimeRangeSelector({
    super.key,
    required this.initialAnchor,
    required this.initialPreset,
    required this.onChange,
  });

  final DateTime initialAnchor;
  final String initialPreset;
  final void Function(DateTime anchor, String preset, DateTime? end) onChange;

  Future<void> _openPicker(
    BuildContext context, {
    required DateTime anchor,
    required String preset,
    required bool includeTime,
  }) async {
    final picked = await showBoardDateTimePicker<BoardDateTimeResult>(
      context: context,
      pickerType: includeTime
          ? DateTimePickerType.datetime
          : DateTimePickerType.date,
      initialDate: anchor,
      minimumDate: DateTime(1900, 1, 1),
      maximumDate: DateTime(2100, 12, 31),
      options: _boardPickerOptions,
    );

    if (picked == null) {
      return;
    }

    // For preset picks we keep the anchor's time of day; only custom picks
    // include the chosen time.
    final next = includeTime
        ? picked
        : DateTime(
            picked.year,
            picked.month,
            picked.day,
            anchor.hour,
            anchor.minute,
          );

    onChange(next, preset, null);
  }

  Future<void> _openDateRangePicker(BuildContext context, String preset) async {
    final initialRange = rangeForPreset(initialAnchor, initialPreset);

    onChange(initialAnchor, preset, null);

    final selection = await showBoardDateTimeMultiPicker(
      context: context,
      pickerType: DateTimePickerType.datetime,
      startDate: initialRange.start,
      endDate: initialRange.end,
      minimumDate: DateTime(1900, 1, 1),
      maximumDate: DateTime(2100, 12, 31),
      options: _boardPickerOptions,
    );

    if (selection == null) {
      return;
    }

    onChange(selection.start, preset, selection.end);
  }

  void _selectPreset(BuildContext context, String preset) {
    onChange(initialAnchor, preset, null);
    _openPicker(
      context,
      anchor: initialAnchor,
      preset: preset,
      includeTime: false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        PresetButton(
          label: Text('Day'),
          isSelected: initialPreset == TimePreset.day,
          onPressed: () => _selectPreset(context, TimePreset.day),
        ),
        PresetButton(
          label: Text('Week'),
          isSelected: initialPreset == TimePreset.week,
          onPressed: () => _selectPreset(context, TimePreset.week),
        ),
        PresetButton(
          label: Text('Month'),
          isSelected: initialPreset == TimePreset.month,
          onPressed: () => _selectPreset(context, TimePreset.month),
        ),
        PresetButton(
          label: Text('Year'),
          isSelected: initialPreset == TimePreset.year,
          onPressed: () => _selectPreset(context, TimePreset.year),
        ),
        PresetButton(
          label: Icon(Icons.date_range),
          isSelected: initialPreset == TimePreset.custom,
          onPressed: () => _openDateRangePicker(context, TimePreset.custom),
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