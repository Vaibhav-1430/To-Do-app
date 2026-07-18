import '../../ai/execution/execution_output.dart';
import '../../ai/execution/output/output_exporter.dart';
import '../integration.dart';
import '../oauth_integration.dart';

/// Google Drive integration.
///
/// Working today (no credentials): notes/reports/PDFs are exported to local
/// files and shared via the OS sheet (reusing the Phase-4 [OutputExporter]) —
/// the user can save those into Drive from the share sheet. Direct Drive API
/// upload/restore needs OAuth.
class DriveIntegration extends OAuthIntegration {
  final OutputExporter exporter;

  DriveIntegration({
    required this.exporter,
    required super.config,
    required super.secureStore,
    required super.logger,
  });

  @override
  String get id => 'drive';
  @override
  String get name => 'Google Drive';

  @override
  List<IntegrationCapability> get capabilities => const [
        IntegrationCapability('export_notes', 'Export notes'),
        IntegrationCapability('backup_report', 'Backup report'),
        IntegrationCapability('save_pdf', 'Save PDF'),
        IntegrationCapability('upload', 'Upload to Drive',
            requiresConfirmation: true),
        IntegrationCapability('restore', 'Restore files'),
      ];

  @override
  Future<IntegrationResult> execute(
      String capabilityId, Map<String, dynamic> params) async {
    final title = params['title'] as String? ?? 'HoneyDo export';
    final content = params['content'] as String? ?? '';

    switch (capabilityId) {
      case 'export_notes':
      case 'backup_report':
        final r = await exporter.saveToFile(ExecutionOutput(
          title: title,
          format: OutputFormat.markdown,
          content: content,
        ));
        return r.success
            ? IntegrationResult.ok('Saved locally: ${r.path}. Share to Drive '
                'from the file.')
            : IntegrationResult.failed(r.detail);

      case 'save_pdf':
        final r = await exporter.saveAsPdf(ExecutionOutput(
          title: title,
          format: OutputFormat.pdfReady,
          content: content,
        ));
        return r.success
            ? IntegrationResult.ok('PDF saved: ${r.path}.')
            : IntegrationResult.failed(r.detail);

      case 'upload':
      case 'restore':
        return IntegrationResult.needsCredentials(name);

      default:
        return IntegrationResult.failed('Unknown capability: $capabilityId');
    }
  }
}
