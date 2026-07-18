import '../../ai/repository/ai_repository.dart';
import '../../services/llm/llm_client.dart';
import '../integration.dart';
import '../oauth_integration.dart';

/// GitHub integration.
///
/// Working today (no credentials): README generation, commit-message and
/// issue *drafts*, and project planning are produced by the AI provider —
/// real content the user can paste into GitHub. NEVER pushes code
/// automatically. Selecting repos and creating real issues/commits needs a
/// GitHub token (OAuth/PAT).
class GithubIntegration extends OAuthIntegration {
  final AIRepository ai;

  GithubIntegration({
    required this.ai,
    required super.config,
    required super.secureStore,
    required super.logger,
  });

  @override
  String get id => 'github';
  @override
  String get name => 'GitHub';

  @override
  List<IntegrationCapability> get capabilities => const [
        IntegrationCapability('generate_readme', 'Generate README'),
        IntegrationCapability('commit_message', 'Commit suggestions'),
        IntegrationCapability('issue_draft', 'Issue drafts'),
        IntegrationCapability('project_plan', 'Project planning'),
        IntegrationCapability('select_repo', 'Repository selection'),
        IntegrationCapability('create_issue', 'Create issue',
            requiresConfirmation: true),
      ];

  @override
  Future<IntegrationResult> execute(
      String capabilityId, Map<String, dynamic> params) async {
    final subject = params['subject'] as String? ?? 'project';

    Future<IntegrationResult> generate(String instruction) async {
      try {
        final res = await ai.generate([
          LlmMessage.user('$instruction for: "$subject". '
              'Return clean markdown, no code fences.'),
        ]);
        return IntegrationResult.ok('Draft generated.',
            data: {'content': res.data});
      } catch (_) {
        return const IntegrationResult.failed(
            'AI provider unavailable — connect Groq to generate content.');
      }
    }

    switch (capabilityId) {
      case 'generate_readme':
        return generate('Write a professional README');
      case 'commit_message':
        return generate('Suggest 3 concise conventional commit messages');
      case 'issue_draft':
        return generate('Draft a well-structured GitHub issue');
      case 'project_plan':
        return generate('Create a milestone-based project plan');
      case 'select_repo':
      case 'create_issue':
        // Needs a GitHub token; and we never push automatically.
        return IntegrationResult.needsCredentials(name);
      default:
        return IntegrationResult.failed('Unknown capability: $capabilityId');
    }
  }
}
