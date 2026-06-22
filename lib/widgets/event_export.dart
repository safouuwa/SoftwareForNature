import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';

import '../controllers/controllers.dart';
import '../models/event.dart';

/// A property of an event that can be included in an export.
class EventField {
  const EventField._();

  static const String title = 'title';
  static const String description = 'description';
  static const String user = 'user';
  static const String startDate = 'startDate';
  static const String endDate = 'endDate';
  static const String group = 'group';
  static const String creationDate = 'creationDate';
  static const String comments = 'comments';

  /// Declaration order, which also fixes the export column order.
  static const List<String> values = [
    title,
    description,
    user,
    startDate,
    endDate,
    group,
    creationDate,
    comments,
  ];

  static const Map<String, String> _labels = {
    title: 'Title',
    description: 'Description',
    user: 'User',
    startDate: 'Start date',
    endDate: 'End date',
    group: 'Group',
    creationDate: 'Creation date',
    comments: 'Comments',
  };

  static String labelOf(String field) => _labels[field]!;
}

class ExportFormat {
  const ExportFormat._();

  static const String json = 'json';
  static const String csv = 'csv';

  static const List<String> values = [json, csv];

  static const Map<String, String> _labels = {json: 'JSON', csv: 'CSV'};
  static const Map<String, String> _extensions = {json: 'json', csv: 'csv'};

  static String labelOf(String format) => _labels[format]!;
  static String extOf(String format) => _extensions[format]!;
}

class EventExporter {
  const EventExporter._();

  /// Builds the chosen file from [events] using only the selected [fields].
  /// This is the slow part (it fetches comments), so run it before the dialog.
  static Future<Uint8List> build({
    required List<Event> events,
    required Set<String> fields,
    required String format,
    required MainController controller,
  }) async {
    // Keep a stable column order matching the declaration order.
    final ordered =
        EventField.values.where(fields.contains).toList(growable: false);

    final rows = <Map<String, Object?>>[];
    for (final event in events) {
      final row = <String, Object?>{};
      for (final field in ordered) {
        row[EventField.labelOf(field)] = await _value(field, event, controller);
      }
      rows.add(row);
    }

    return format == ExportFormat.json
        ? _buildJson(rows)
        : _buildCsv(ordered, rows);
  }

  /// Shows a Save As dialog; returns the saved path, or null if cancelled.
  static Future<String?> save({
    required Uint8List bytes,
    required String format,
  }) async {
    final ext = ExportFormat.extOf(format);
    final typeGroup = XTypeGroup(
      label: ExportFormat.labelOf(format),
      extensions: [ext],
    );
    final location = await getSaveLocation(
      suggestedName: 'events_export.$ext',
      acceptedTypeGroups: [typeGroup],
    );
    if (location == null) return null;
    await File(location.path).writeAsBytes(bytes);
    return location.path;
  }

  static Future<Object?> _value(
    String field,
    Event event,
    MainController controller,
  ) async {
    switch (field) {
      case EventField.title:
        return event.title;
      case EventField.description:
        return event.description;
      case EventField.user:
        return controller.getCreatorForEvent(event)?.name ?? '';
      case EventField.startDate:
        return _formatDate(event.startdate);
      case EventField.endDate:
        return _formatDate(event.enddate);
      case EventField.group:
        return controller.getGroupForEvent(event)?.name ?? '';
      case EventField.creationDate:
        return event.createdAt == null ? '' : _formatDate(event.createdAt!);
      case EventField.comments:
        final comments = await controller.commentsForEvent(event.id);
        return comments.map((c) => c.text).toList();
      default:
        throw ArgumentError('Unknown event field: $field');
    }
  }

  static String _formatDate(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${d.year}-${two(d.month)}-${two(d.day)} '
        '${two(d.hour)}:${two(d.minute)}';
  }

  static Uint8List _buildJson(List<Map<String, Object?>> rows) {
    const encoder = JsonEncoder.withIndent('  ');
    return Uint8List.fromList(utf8.encode(encoder.convert(rows)));
  }

  static Uint8List _buildCsv(
    List<String> fields,
    List<Map<String, Object?>> rows,
  ) {
    final buffer = StringBuffer();
    buffer.writeln(fields.map((f) => _csvCell(EventField.labelOf(f))).join(','));
    for (final row in rows) {
      buffer.writeln(
        fields
            .map((f) => _csvCell(_csvValue(row[EventField.labelOf(f)])))
            .join(','),
      );
    }
    return Uint8List.fromList(utf8.encode(buffer.toString()));
  }

  // Comments arrive as a list; flatten them to a single cell.
  static String _csvValue(Object? value) {
    if (value is List) return value.join('; ');
    return value?.toString() ?? '';
  }

  // Quote a CSV cell and escape embedded quotes per RFC 4180.
  static String _csvCell(String value) {
    final escaped = value.replaceAll('"', '""');
    return '"$escaped"';
  }
}
