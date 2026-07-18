import 'dart:convert';

import 'package:csv/csv.dart';

import '../../ai/ai_engine/ai_types.dart';
import '../../ai/execution/execution_output.dart';
import '../../ai/execution/output/output_exporter.dart';
import '../../models/task.dart';

enum ExportFormat { json, markdown, csv, pdf }

extension ExportFormatX on ExportFormat {
  String get label => name.toUpperCase();
}

/// Exports the user's data in JSON / Markdown / CSV / PDF. Serialization is
/// pure (testable without any plugin); writing to a file / share sheet reuses
/// the Phase-4 [OutputExporter] so there's no duplicate file logic.
class DataExportService {
  final OutputExporter exporter;
  const DataExportService(this.exporter);

  /// Serialize [tasks] to the given [format] and return the text payload
  /// (PDF returns markdown that the exporter renders to a PDF file).
  String serializeTasks(List<Task> tasks, ExportFormat format) {
    switch (format) {
      case ExportFormat.json:
        // Use a JSON-safe projection — Task.toMap() contains Firestore
        // Timestamps which are not JSON-encodable.
        return const JsonEncoder.withIndent('  ')
            .convert(tasks.map(_taskJson).toList());
      case ExportFormat.markdown:
      case ExportFormat.pdf:
        final b = StringBuffer('# HoneyDo Tasks\n\n');
        for (final t in tasks) {
          b.writeln('- ${t.isCompleted ? '[x]' : '[ ]'} **${t.title}** '
              '(${t.priority.key}, due ${_d(t.dateTime)})');
        }
        return b.toString();
      case ExportFormat.csv:
        final rows = <List<dynamic>>[
          ['title', 'completed', 'priority', 'due', 'category', 'estMinutes'],
          ...tasks.map((t) => [
                t.title,
                t.isCompleted,
                t.priority.key,
                _d(t.dateTime),
                t.ai?.category.key ?? 'general',
                t.estimatedMinutes,
              ]),
        ];
        return const ListToCsvConverter().convert(rows);
    }
  }

  /// Serialize an arbitrary analytics/report map to JSON or CSV.
  String serializeMap(Map<String, dynamic> data, ExportFormat format) {
    if (format == ExportFormat.csv) {
      final rows = <List<dynamic>>[
        ['key', 'value'],
        ...data.entries.map((e) => [e.key, e.value]),
      ];
      return const ListToCsvConverter().convert(rows);
    }
    return const JsonEncoder.withIndent('  ').convert(data);
  }

  /// Write [content] to a file (or PDF) via the shared exporter and return
  /// the saved path.
  Future<ExportResult> writeExport(
      String title, String content, ExportFormat format) {
    final output = ExecutionOutput(
      title: title,
      format: format == ExportFormat.pdf
          ? OutputFormat.pdfReady
          : (format == ExportFormat.json
              ? OutputFormat.json
              : OutputFormat.text),
      content: content,
    );
    return format == ExportFormat.pdf
        ? exporter.saveAsPdf(output)
        : exporter.saveToFile(output);
  }

  /// Convenience: serialize + write in one step, then offer the share sheet.
  Future<ExportResult> exportTasks(
      List<Task> tasks, ExportFormat format) async {
    final content = serializeTasks(tasks, format);
    return writeExport('honeydo_tasks_${format.name}', content, format);
  }

  /// A JSON-safe projection of a task (no Firestore Timestamps).
  Map<String, dynamic> _taskJson(Task t) => {
        'id': t.id,
        'title': t.title,
        'description': t.description,
        'completed': t.isCompleted,
        'priority': t.priority.key,
        'due': t.dateTime.toIso8601String(),
        'reminder': t.reminder?.toIso8601String(),
        'estimatedMinutes': t.estimatedMinutes,
        'tags': t.tags,
        'category': t.ai?.category.key ?? 'general',
        'createdAt': t.createdAt.toIso8601String(),
        'completedAt': t.completedAt?.toIso8601String(),
        'recurrence': t.recurrence.kind.key,
      };

  String _d(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
}
