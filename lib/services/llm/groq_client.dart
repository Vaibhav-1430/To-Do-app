import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'llm_client.dart';

/// Real Groq API client (OpenAI-compatible `/chat/completions`).
///
/// Security: the API key is read once at construction from the environment
/// and is only ever placed in the Authorization header. It is never logged,
/// never included in exception messages, and never serialized.
///
/// Reliability: transient failures (429 / 5xx / network / timeout) are
/// retried with exponential backoff that respects a `Retry-After` header.
class GroqClient implements LlmClient {
  final String _apiKey;
  final String model;
  final Uri _endpoint;
  final http.Client _http;
  final Duration timeout;
  final int maxRetries;
  final Duration baseBackoff;

  GroqClient({
    required String apiKey,
    this.model = 'llama-3.3-70b-versatile',
    String baseUrl = 'https://api.groq.com/openai/v1',
    http.Client? httpClient,
    this.timeout = const Duration(seconds: 30),
    this.maxRetries = 2,
    this.baseBackoff = const Duration(milliseconds: 600),
  })  : _apiKey = apiKey.trim(),
        _endpoint = Uri.parse('$baseUrl/chat/completions'),
        _http = httpClient ?? http.Client();

  @override
  String get providerName => 'Groq';

  @override
  bool get isConfigured => _apiKey.isNotEmpty;

  @override
  Future<LlmResponse> complete(LlmRequest request) async {
    if (!isConfigured) {
      throw const LlmException(
        LlmErrorKind.missingApiKey,
        'GROQ_API_KEY is not set. Add it to your .env file.',
      );
    }

    final body = jsonEncode({
      'model': model,
      'messages': request.messages.map((m) => m.toWire()).toList(),
      'temperature': request.temperature,
      'max_tokens': request.maxTokens,
      if (request.jsonMode) 'response_format': {'type': 'json_object'},
    });

    LlmException? lastError;
    for (var attempt = 0; attempt <= maxRetries; attempt++) {
      try {
        return await _send(body);
      } on LlmException catch (e) {
        lastError = e;
        if (!e.isTransient || attempt == maxRetries) rethrow;
        final wait = e.retryAfter ?? (baseBackoff * (1 << attempt));
        await Future<void>.delayed(wait);
      }
    }
    // Unreachable (loop either returns or rethrows), but satisfies analysis.
    throw lastError ??
        const LlmException(LlmErrorKind.unknown, 'Groq request failed.');
  }

  Future<LlmResponse> _send(String body) async {
    late http.Response res;
    try {
      res = await _http
          .post(
            _endpoint,
            headers: {
              'Authorization': 'Bearer $_apiKey',
              'Content-Type': 'application/json',
            },
            body: body,
          )
          .timeout(timeout);
    } on TimeoutException {
      throw const LlmException(
          LlmErrorKind.timeout, 'Groq request timed out.');
    } catch (e) {
      // Network-level failure — do NOT interpolate anything key-adjacent.
      throw LlmException(LlmErrorKind.network,
          'Network error contacting Groq: ${e.runtimeType}');
    }

    return _handleResponse(res);
  }

  LlmResponse _handleResponse(http.Response res) {
    final status = res.statusCode;

    if (status == 200) return _parseSuccess(res.body);

    // Map error statuses to typed, actionable exceptions.
    switch (status) {
      case 401:
      case 403:
        throw const LlmException(LlmErrorKind.invalidApiKey,
            'Groq rejected the API key (unauthorized).');
      case 429:
        throw LlmException(
          LlmErrorKind.rateLimited,
          'Groq rate limit reached.',
          retryAfter: _retryAfter(res),
        );
      case >= 500:
        throw LlmException(
            LlmErrorKind.serverError, 'Groq server error ($status).');
      default:
        throw LlmException(LlmErrorKind.badResponse,
            'Unexpected Groq response ($status): ${_safeError(res.body)}');
    }
  }

  LlmResponse _parseSuccess(String body) {
    try {
      final json = jsonDecode(body) as Map<String, dynamic>;
      final choices = json['choices'] as List?;
      if (choices == null || choices.isEmpty) {
        throw const LlmException(
            LlmErrorKind.badResponse, 'Groq returned no choices.');
      }
      final content =
          (choices.first['message']?['content'] as String?)?.trim() ?? '';
      final usage = json['usage'] as Map<String, dynamic>?;
      return LlmResponse(
        content: content,
        model: json['model']?.toString() ?? model,
        promptTokens: (usage?['prompt_tokens'] as num?)?.toInt(),
        completionTokens: (usage?['completion_tokens'] as num?)?.toInt(),
      );
    } on LlmException {
      rethrow;
    } catch (_) {
      throw const LlmException(
          LlmErrorKind.badResponse, 'Could not parse Groq response.');
    }
  }

  Duration? _retryAfter(http.Response res) {
    final header = res.headers['retry-after'];
    if (header == null) return null;
    final seconds = int.tryParse(header.trim());
    return seconds == null ? null : Duration(seconds: seconds);
  }

  /// Extract a provider error message without leaking anything sensitive.
  String _safeError(String body) {
    try {
      final json = jsonDecode(body) as Map<String, dynamic>;
      final msg = json['error']?['message'];
      return msg?.toString() ?? 'no detail';
    } catch (_) {
      return 'unparseable body';
    }
  }

  void dispose() => _http.close();
}
