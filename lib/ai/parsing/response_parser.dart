import 'dart:convert';

/// Robustly extracts JSON from LLM output.
///
/// Even with `response_format: json_object`, models occasionally wrap JSON in
/// ```json fences or add a stray sentence. This parser strips fences and, as
/// a last resort, extracts the outermost balanced `{...}` block, so a slightly
/// misbehaving response still parses instead of failing the whole request.
class ResponseParser {
  ResponseParser._();

  /// Returns a decoded JSON map, or null if none can be recovered.
  static Map<String, dynamic>? tryParseObject(String raw) {
    final cleaned = _stripFences(raw).trim();

    // Fast path: the whole thing is valid JSON.
    final direct = _decodeMap(cleaned);
    if (direct != null) return direct;

    // Fallback: find the outermost balanced object.
    final block = _extractBalancedObject(cleaned);
    if (block != null) return _decodeMap(block);

    return null;
  }

  static Map<String, dynamic>? _decodeMap(String s) {
    try {
      final decoded = jsonDecode(s);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }

  /// Remove ```json ... ``` or ``` ... ``` fences.
  static String _stripFences(String s) {
    var out = s.trim();
    if (out.startsWith('```')) {
      final firstNewline = out.indexOf('\n');
      if (firstNewline != -1) out = out.substring(firstNewline + 1);
      final lastFence = out.lastIndexOf('```');
      if (lastFence != -1) out = out.substring(0, lastFence);
    }
    return out;
  }

  /// Extract the first balanced `{...}` region, respecting strings/escapes.
  static String? _extractBalancedObject(String s) {
    final start = s.indexOf('{');
    if (start == -1) return null;

    var depth = 0;
    var inString = false;
    var escaped = false;

    for (var i = start; i < s.length; i++) {
      final ch = s[i];
      if (escaped) {
        escaped = false;
        continue;
      }
      if (ch == r'\') {
        escaped = true;
        continue;
      }
      if (ch == '"') {
        inString = !inString;
        continue;
      }
      if (inString) continue;
      if (ch == '{') depth++;
      if (ch == '}') {
        depth--;
        if (depth == 0) return s.substring(start, i + 1);
      }
    }
    return null;
  }

  // ---- typed field helpers (defensive against loose model output) ------

  static String str(Map<String, dynamic> m, String key, [String or = '']) =>
      m[key]?.toString().trim() ?? or;

  static int intOr(Map<String, dynamic> m, String key, int or) {
    final v = m[key];
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v) ?? or;
    return or;
  }

  static double doubleOr(Map<String, dynamic> m, String key, double or) {
    final v = m[key];
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v) ?? or;
    return or;
  }

  static bool boolOr(Map<String, dynamic> m, String key, bool or) {
    final v = m[key];
    if (v is bool) return v;
    if (v is String) return v.toLowerCase() == 'true';
    return or;
  }

  static DateTime? dateOrNull(Map<String, dynamic> m, String key) {
    final v = m[key];
    if (v == null) return null;
    final s = v.toString();
    if (s.isEmpty || s.toLowerCase() == 'null') return null;
    return DateTime.tryParse(s);
  }

  static List<String> stringList(Map<String, dynamic> m, String key) {
    final v = m[key];
    if (v is List) {
      return v.map((e) => e.toString()).where((e) => e.isNotEmpty).toList();
    }
    return const [];
  }
}
