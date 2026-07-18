import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Secure accessor for AI-related environment configuration.
///
/// Wraps flutter_dotenv so the rest of the app never reads raw env vars and
/// so we have exactly one place that touches the key. The key value is never
/// logged or exposed — only its presence is observable via [hasGroqKey].
class AiEnv {
  AiEnv._();

  /// Load `.env` from bundled assets. Safe to call once at startup; if the
  /// file is missing (e.g. a fresh clone without a key), loading is a no-op
  /// and the app runs in offline/heuristic mode.
  static Future<void> load() async {
    try {
      await dotenv.load(fileName: '.env');
    } catch (_) {
      // No .env bundled — app degrades to offline AI. Never fatal.
    }
  }

  static String get groqApiKey => _read('GROQ_API_KEY');

  static bool get hasGroqKey => groqApiKey.isNotEmpty;

  static String get groqModel {
    final override = _read('GROQ_MODEL');
    return override.isEmpty ? 'llama-3.3-70b-versatile' : override;
  }

  static String _read(String key) {
    if (!dotenv.isInitialized) return '';
    return (dotenv.maybeGet(key) ?? '').trim();
  }
}
