import '../execution_output.dart';

/// Where a saved file ended up.
class ExportResult {
  final bool success;
  final String? path;
  final String detail;
  const ExportResult.saved(this.path, [this.detail = 'Saved'])
      : success = true;
  const ExportResult.failed(this.detail)
      : success = false,
        path = null;
}

/// Abstraction over local file writes, PDF generation and the OS share sheet.
/// Agents depend on this, never on path_provider / printing directly.
abstract class OutputExporter {
  /// Persist [output] to a local file in the app's documents area.
  Future<ExportResult> saveToFile(ExecutionOutput output);

  /// Generate a PDF from [output] (markdown/pdf-ready content) and save it.
  Future<ExportResult> saveAsPdf(ExecutionOutput output);

  /// Open the OS share sheet for [output]'s content.
  Future<ExportResult> share(ExecutionOutput output);
}

/// Recording no-op used in tests and headless runs.
class FakeOutputExporter implements OutputExporter {
  final List<String> saved = [];
  final List<String> shared = [];

  @override
  Future<ExportResult> saveToFile(ExecutionOutput output) async {
    saved.add('file:${output.fileStem}.${output.fileExtension}');
    return ExportResult.saved('/fake/${output.fileStem}.${output.fileExtension}');
  }

  @override
  Future<ExportResult> saveAsPdf(ExecutionOutput output) async {
    saved.add('pdf:${output.fileStem}.pdf');
    return ExportResult.saved('/fake/${output.fileStem}.pdf');
  }

  @override
  Future<ExportResult> share(ExecutionOutput output) async {
    shared.add(output.title);
    return const ExportResult.saved(null, 'Shared');
  }
}
