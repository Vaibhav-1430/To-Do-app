import '../services/ai_env.dart';
import '../services/llm/groq_client.dart';
import 'repository/ai_repository.dart';
import 'repository/composite_repository.dart';
import 'repository/fallback_repository.dart';
import 'repository/groq_repository.dart';

/// A selectable AI provider.
enum AiProviderKind { groq, openai, gemini, claude, offline }

extension AiProviderKindX on AiProviderKind {
  String get key => name;
  String get label {
    switch (this) {
      case AiProviderKind.groq:
        return 'Groq';
      case AiProviderKind.openai:
        return 'OpenAI';
      case AiProviderKind.gemini:
        return 'Gemini';
      case AiProviderKind.claude:
        return 'Claude';
      case AiProviderKind.offline:
        return 'Offline';
    }
  }

  static AiProviderKind fromKey(String? k) => AiProviderKind.values
      .firstWhere((p) => p.name == k, orElse: () => AiProviderKind.groq);
}

/// Describes a provider's availability for the settings UI.
class AiProviderInfo {
  final AiProviderKind kind;
  final bool available;
  final String detail;
  const AiProviderInfo(this.kind, this.available, this.detail);
}

/// Chooses and builds the active [AIRepository] from a provider selection.
///
/// "Changing provider should require only configuration" — this is that
/// configuration surface. Groq and Offline are fully implemented; OpenAI /
/// Gemini / Claude are future extension points (their [AIRepository] would be
/// a new `LlmClient` + `GroqRepository`-style wrapper, since all are
/// OpenAI-compatible chat completions). Selecting an unavailable provider
/// falls back to Offline rather than failing.
class ModelManager {
  AiProviderKind _selected;

  ModelManager({AiProviderKind? selected})
      : _selected = selected ??
            (AiEnv.hasGroqKey ? AiProviderKind.groq : AiProviderKind.offline);

  AiProviderKind get selected => _selected;

  /// Persisted selection is applied on next build (see [buildRepository]).
  /// Returns true if the selection actually changed.
  bool select(AiProviderKind kind) {
    if (_selected == kind) return false;
    _selected = kind;
    return true;
  }

  bool isAvailable(AiProviderKind kind) {
    switch (kind) {
      case AiProviderKind.groq:
        return AiEnv.hasGroqKey;
      case AiProviderKind.offline:
        return true;
      case AiProviderKind.openai:
      case AiProviderKind.gemini:
      case AiProviderKind.claude:
        return false; // future — needs its client + key
    }
  }

  /// Whether the active repository will use a live LLM (drives the LLM
  /// classifier toggle in AiCore).
  bool get isLive => isAvailable(_selected) && _selected != AiProviderKind.offline;

  List<AiProviderInfo> describe() => AiProviderKind.values.map((k) {
        final avail = isAvailable(k);
        return AiProviderInfo(
          k,
          avail,
          switch (k) {
            AiProviderKind.groq =>
              avail ? 'Connected (key set).' : 'Add GROQ_API_KEY to enable.',
            AiProviderKind.offline => 'Always available (heuristic).',
            _ => 'Future provider — implement its LlmClient to enable.',
          },
        );
      }).toList();

  /// Build the repository for the current selection. Falls back to Offline
  /// for unavailable providers.
  AIRepository buildRepository() {
    if (_selected == AiProviderKind.groq && AiEnv.hasGroqKey) {
      return CompositeRepository(
        primary: GroqRepository(GroqClient(
          apiKey: AiEnv.groqApiKey,
          model: AiEnv.groqModel,
        )),
        fallback: FallbackRepository(),
      );
    }
    // Offline (or any not-yet-available provider) → honest offline repo.
    return FallbackRepository();
  }
}
