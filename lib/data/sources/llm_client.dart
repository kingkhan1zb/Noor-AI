import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/config/env.dart';
import '../../domain/services/prompt_builder.dart';

class LlmException implements Exception {
  const LlmException(this.message);

  final String message;

  @override
  String toString() => 'LlmException: $message';
}

/// Direct HTTP client for OpenAI-compatible chat-completions APIs.
///
/// No backend is involved. Keys are injected at build/run time and never logged.
class LlmClient {
  LlmClient(this.config, {http.Client? client}) : _client = client ?? http.Client();

  final LlmConfig config;
  final http.Client _client;

  Uri get endpoint {
    final base = config.baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    return Uri.parse('$base/chat/completions');
  }

  /// Returns the raw `message.content` so callers can apply strict typed parsing.
  Future<String> complete({
    required List<LlmMessage> messages,
    int? maxTokens,
    double? temperature,
  }) async {
    if (!config.isConfigured) {
      throw const LlmException('LLM is not configured; falling back to offline guidance.');
    }
    final tokenLimit = (maxTokens ?? config.maxTokens).clamp(64, 4096).toInt();
    final body = <String, dynamic>{
      'model': config.model,
      'messages': messages.map((m) => m.toJson()).toList(growable: false),
      config.maxTokensField: tokenLimit,
      'temperature': (temperature ?? config.temperature).clamp(0.0, 1.0),
      'response_format': <String, dynamic>{'type': 'json_object'},
    };
    final encodedBody = jsonEncode(body);
    Object? lastError;

    for (var attempt = 0; attempt <= config.maxRetries; attempt++) {
      try {
        final response = await _client
            .post(
              endpoint,
              headers: <String, String>{
                'Content-Type': 'application/json',
                'Authorization': 'Bearer ${config.apiKey}',
              },
              body: encodedBody,
            )
            .timeout(config.timeout);

        if (response.statusCode == 429 || response.statusCode >= 500) {
          lastError = LlmException('Provider returned ${response.statusCode}.');
          if (attempt < config.maxRetries) {
            await Future<void>.delayed(config.backoffForAttempt(attempt));
            continue;
          }
        }
        if (response.statusCode < 200 || response.statusCode >= 300) {
          throw LlmException('Provider rejected the request (${response.statusCode}).');
        }
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        final choices = decoded['choices'] as List<dynamic>?;
        if (choices == null || choices.isEmpty) {
          throw const LlmException('Provider returned no choices.');
        }
        final message = (choices.first as Map<String, dynamic>)['message'] as Map<String, dynamic>?;
        final content = message?['content'];
        if (content is! String || content.trim().isEmpty) {
          throw const LlmException('Provider returned an empty response.');
        }
        return content;
      } on TimeoutException catch (error) {
        lastError = error;
      } on http.ClientException catch (error) {
        lastError = error;
      } on FormatException catch (error) {
        throw LlmException('Invalid provider response: ${error.message}');
      } on LlmException catch (error) {
        lastError = error;
      }

      if (attempt < config.maxRetries) {
        await Future<void>.delayed(config.backoffForAttempt(attempt));
      }
    }
    throw LlmException('Request failed after ${config.maxRetries + 1} attempt(s): $lastError');
  }

  void close() => _client.close();
}
