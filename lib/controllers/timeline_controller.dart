import 'dart:math' as math;

import 'package:flutter/material.dart';

class TimelineController extends ChangeNotifier {
  List<String> categories = [
    'Vulcanic',
    'Glacial',
    'Tropical',
    'Temperate',
    'Arid',
    'Seismological',
    'Volcanic',
  ];

  DateTimeRange currentTimeView = DateTimeRange(
    start: DateTime(2024, 1, 1, 0, 0, 0),
    end: DateTime(2024, 1, 2, 0, 0, 0),
  );

  void updateCurrentTimeView(DateTimeRange newTimeView) {
    currentTimeView = newTimeView;
    notifyListeners();
  }

  List<Map<String, String>> events = [
    {
      'Name': 'Event 1',
      'StartDate': '2024-01-01 06:00:00',
      'EndDate': '2024-01-01 07:00:00',
      'Description': 'Description of Event 1',
      'Category': 'Vulcanic',
    },
    {
      'Name': 'Event 2',
      'StartDate': '2024-01-01 08:00:00',
      'EndDate': '2024-01-01 09:30:00',
      'Description': 'Description of Event 2',
      'Category': 'Glacial',
    },
    {
      'Name': 'Event 3',
      'StartDate': '2024-01-01 10:00:00',
      'EndDate': '2024-01-01 11:00:00',
      'Description': 'Description of Event 3',
      'Category': 'Tropical',
    },
    {
      'Name': 'Event 4',
      'StartDate': '2024-01-02 06:00:00',
      'EndDate': '2024-01-02 07:00:00',
      'Description': 'Description of Event 4',
      'Category': 'Vulcanic',
    },
  ];

  List<Map<String, String>> getEventsForRow(String category) {
    return events.where((event) {
      final startDate = event['StartDate'];
      final endDate = event['EndDate'];

      if (event['Category'] != category || startDate == null || endDate == null) {
        return false;
      }

      final start = DateTime.parse(startDate);
      final end = DateTime.parse(endDate);

      return start.isBefore(currentTimeView.end) &&
          end.isAfter(currentTimeView.start);
    }).toList();
  }

  DateTimeRange clampToView(DateTime start, DateTime end) {
    final clampedStart =
        start.isBefore(currentTimeView.start) ? currentTimeView.start : start;
    final clampedEnd =
        end.isAfter(currentTimeView.end) ? currentTimeView.end : end;

    return DateTimeRange(start: clampedStart, end: clampedEnd);
  }

  double positionFor(DateTime start, double timelineWidth) {
    final viewDurationMs =
        currentTimeView.duration.inMilliseconds.toDouble().clamp(1, double.infinity);
    final offsetMs =
        start.difference(currentTimeView.start).inMilliseconds.toDouble();

    return (offsetMs / viewDurationMs) * timelineWidth;
  }

  double widthFor(DateTime start, DateTime end, double timelineWidth) {
    final viewDurationMs =
        currentTimeView.duration.inMilliseconds.toDouble().clamp(1, double.infinity);
    final eventDurationMs = end.difference(start).inMilliseconds.toDouble();
    final width = (eventDurationMs / viewDurationMs) * timelineWidth;

    return math.max(width, 12);
  }
}
