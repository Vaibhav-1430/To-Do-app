/// Provider-agnostic LLM contract.
///
/// This is the seam that makes the AI provider swappable: Groq today,
/// OpenAI / Claude / Gemini tomorrow. Business logic (repositories, prompt
/// engine, services) depends ONLY on [LlmClient] — never on Groq directly —
/// so changing providers means writing one new [LlmClient] implementation
/// and rewiring the composition root. Nothing else changes.
library;

/// Role of a message in a chat completion.
enum LlmRole { system, user, assistant }

extension LlmRoleX on LlmRole {
  String get wire {
    switch (this) {
      case LlmRole.system:
        return 'system';
      case LlmRole.user:
        return 'user';
      case LlmRole.assistant:
        return 'assistant';
    }
  }
}

/// A single message in a conversation sent to the model.
class LlmMessage {
  final LlmRole role;
  final String content;

  const LlmMessage(this.role, this.content);

  const LlmMessage.system(this.content) : role = LlmRole.system;
  const LlmMessage.user(this.content) : role = LlmRole.user;
  const LlmMessage.assistant(this.content) : role = LlmRole.assistant;

  Map<String, String> toWire() => {'role': role.wire, 'content': content};
}

/// A completion request. `jsonMode` asks the provider to constrain output to
/// valid JSON when supported (Groq/OpenAI honor `response_format`).
class LlmRequest {
  final List<LlmMessage> messages;
  final double temperature;
  final int maxTokens;
  final bool jsonMode;

  const LlmRequest({
    required this.messages,
    this.temperature = 0.4,
    this.maxTokens = 1024,
    this.jsonMode = false,
  });
}

/// A completion response.
class LlmResponse {
  final String content;
  final String model;
  final int? promptTokens;
  final int? completionTokens;

  const LlmResponse({
    required this.content,
    required this.model,
    this.promptTokens,
    this.completionTokens,
  });
}

/// Why an LLM call failed — lets callers react (retry, fall back, warn).
enum LlmErrorKind {
  missingApiKey,
  invalidApiKey,
  rateLimited,
  timeout,
  network,
  badResponse,
  serverError,
  unknown,
}

class LlmException implements Exception {
  final LlmErrorKind kind;
  final String message;

  /// For rate-limit errors: how long the provider asked us to wait.
  final Duration? retryAfter;

  const LlmException(this.kind, this.message, {this.retryAfter});

  /// True when retrying the same request could plausibly succeed.
  bool get isTransient =>
      kind == LlmErrorKind.rateLimited ||
      kind == LlmErrorKind.timeout ||
      kind == LlmErrorKind.network ||
      kind == LlmErrorKind.serverError;

  @override
  String toString() => 'LlmException(${kind.name}): $message';
}

/// The contract every provider implements.
abstract class LlmClient {
  /// Human-readable provider name (e.g. "Groq").
  String get providerName;

  /// Whether the client is configured well enough to attempt a call
  /// (e.g. an API key is present). Callers use this to decide fallback
  /// WITHOUT triggering a network round-trip.
  bool get isConfigured;

  /// Send a chat completion. Throws [LlmException] on failure.
  Future<LlmResponse> complete(LlmRequest request);
}
