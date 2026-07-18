import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../execution_output.dart';
import 'output_exporter.dart';

/// Real exporter: writes files to the app documents dir, renders PDFs with
/// the `pdf`/`printing` packages, and shares via the OS sheet (`share_plus`).
class RealOutputExporter implements OutputExporter {
  const RealOutputExporter();

  @override
  Future<ExportResult> saveToFile(ExecutionOutput output) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final outputs = Directory('${dir.path}/honeydo_outputs');
      if (!outputs.existsSync()) outputs.createSync(recursive: true);
      final file = File(
          '${outputs.path}/${output.fileStem}.${output.fileExtension}');
      await file.writeAsString(output.content);
      return ExportResult.saved(file.path);
    } catch (e) {
      return ExportResult.failed('Save failed: ${e.runtimeType}');
    }
  }

  @override
  Future<ExportResult> saveAsPdf(ExecutionOutput output) async {
    try {
      final doc = pw.Document();
      doc.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          build: (context) => [
            pw.Header(level: 0, child: pw.Text(output.title)),
            pw.Paragraph(text: output.content),
          ],
        ),
      );
      final bytes = await doc.save();
      final dir = await getApplicationDocumentsDirectory();
      final outputs = Directory('${dir.path}/honeydo_outputs');
      if (!outputs.existsSync()) outputs.createSync(recursive: true);
      final file = File('${outputs.path}/${output.fileStem}.pdf');
      await file.writeAsBytes(bytes);
      return ExportResult.saved(file.path);
    } catch (e) {
      return ExportResult.failed('PDF export failed: ${e.runtimeType}');
    }
  }

  @override
  Future<ExportResult> share(ExecutionOutput output) async {
    try {
      await Share.share(output.content, subject: output.title);
      return const ExportResult.saved(null, 'Shared');
    } catch (e) {
      return ExportResult.failed('Share failed: ${e.runtimeType}');
    }
  }
}
