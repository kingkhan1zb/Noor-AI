import 'dart:convert';

/// Extracts a single JSON object from an LLM response.
///
/// Some models wrap JSON in Markdown fences or add a short preamble even when
/// asked for `response_format: json_object`; this keeps parsing strict without
/// accepting arbitrary text.
Map<String, dynamic> parseJsonObject(String raw) {
  var text = raw.trim();
  if (text.startsWith('```')) {
    final firstLineBreak = text.indexOf('\n');
    if (firstLineBreak != -1) text = text.substring(firstLineBreak + 1);
    final closing = text.lastIndexOf('```');
    if (closing != -1) text = text.substring(0, closing);
  }
  text = text.trim();
  final start = text.indexOf('{');
  final end = text.lastIndexOf('}');
  if (start == -1 || end <= start) {
    throw const FormatException('Model response did not contain a JSON object.');
  }
  final decoded = jsonDecode(text.substring(start, end + 1));
  if (decoded is! Map<String, dynamic>) {
    throw const FormatException('Model response JSON must be an object.');
  }
  return decoded;
}
