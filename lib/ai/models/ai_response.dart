/// A generic envelope for any AI-generated result, carrying provenance so
/// the UI can honestly show whether a response came from the real model or
/// the offline fallback.
library;

enum AiSource { groq, fallback, cache }

class AIResponse<T> {
  final T data;
  final AiSource source;
  final String? model;
  final String? rawText;

  const AIResponse({
    required this.data,
    required this.source,
    this.model,
    this.rawText,
  });

  bool get isReal => source == AiSource.groq || source == AiSource.cache;

  AIResponse<R> map<R>(R Function(T) f) => AIResponse<R>(
        data: f(data),
        source: source,
        model: model,
        rawText: rawText,
      );
}
