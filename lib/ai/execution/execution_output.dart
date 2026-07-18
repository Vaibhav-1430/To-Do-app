/// A concrete artifact produced by an agent execution — the "output" the
/// brief requires (markdown, text, JSON, code, PDF-ready content, notes).
library;

enum OutputFormat { markdown, text, json, code, pdfReady }

extension OutputFormatX on OutputFormat {
  String get key => name;

  static OutputFormat fromKey(String? key) => OutputFormat.values.firstWhere(
        (f) => f.name == key,
        orElse: () => OutputFormat.text,
      );

  /// Sensible file extension for exports.
  String get extension {
    switch (this) {
      case OutputFormat.markdown:
      case OutputFormat.pdfReady:
        return 'md';
      case OutputFormat.json:
        return 'json';
      case OutputFormat.code:
        return 'txt'; // language-specific ext set per-output when known
      case OutputFormat.text:
        return 'txt';
    }
  }
}

class ExecutionOutput {
  final String title;
  final OutputFormat format;
  final String content;

  /// Optional language hint for code outputs (e.g. "dart", "python").
  final String? language;

  /// Structured extras (recipient, subject, quiz items, etc).
  final Map<String, dynamic> meta;

  const ExecutionOutput({
    required this.title,
    required this.format,
    required this.content,
    this.language,
    this.meta = const {},
  });

  /// A short filename stem derived from the title.
  String get fileStem => title
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
      .replaceAll(RegExp(r'^_|_$'), '')
      .padRight(1, 'x');

  String get fileExtension {
    if (format == OutputFormat.code && language != null) {
      return _langExt(language!);
    }
    return format.extension;
  }

  static String _langExt(String lang) {
    switch (lang.toLowerCase()) {
      case 'dart':
        return 'dart';
      case 'python':
      case 'py':
        return 'py';
      case 'javascript':
      case 'js':
        return 'js';
      case 'typescript':
      case 'ts':
        return 'ts';
      case 'java':
        return 'java';
      case 'c++':
      case 'cpp':
        return 'cpp';
      case 'c':
        return 'c';
      default:
        return 'txt';
    }
  }

  Map<String, dynamic> toMap() => {
        'title': title,
        'format': format.key,
        'content': content,
        'language': language,
        'meta': meta,
      };

  factory ExecutionOutput.fromMap(Map<String, dynamic> map) => ExecutionOutput(
        title: map['title']?.toString() ?? 'Output',
        format: OutputFormatX.fromKey(map['format'] as String?),
        content: map['content']?.toString() ?? '',
        language: map['language']?.toString(),
        meta: (map['meta'] as Map?)?.cast<String, dynamic>() ?? const {},
      );
}
