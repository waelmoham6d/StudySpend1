import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../config/app_config.dart';
import 'ai_extraction.dart';

class AiService {
  AiService({http.Client? client, Uri? baseUri})
      : _client = client ?? http.Client(),
        _baseUri = baseUri;
  final http.Client _client;
  final Uri? _baseUri;

  Future<List<AiExtraction>> extractText(String text) async {
    if (text.trim().isEmpty) {
      throw const FormatException('Enter a transaction first.');
    }
    final data = await _post('/api/extract-batch', {
      'text': text.trim(),
      'current_date': _today(),
    });
    final rows = data['transactions'];
    if (rows is! List ||
        rows.isEmpty ||
        rows.length > 10 ||
        rows.any((row) => row is! Map)) {
      throw const FormatException('Invalid AI transaction list.');
    }
    return rows
        .map((row) =>
            AiExtraction.fromJson(Map<String, dynamic>.from(row as Map)))
        .toList();
  }

  Future<AiExtraction> extractReceipt(List<int> bytes, String mimeType) async {
    final data = await _post('/api/extract-receipt', {
      'image_base64': base64Encode(bytes),
      'mime_type': mimeType,
      'current_date': _today(),
    });
    return AiExtraction.fromJson(_transactionObject(data));
  }

  Future<String> explain(Map<String, Object?> summary) async {
    final data = await _post('/api/explain', {'summary': summary});
    final text = data['explanation']?.toString().trim() ?? '';
    if (text.isEmpty) {
      throw const FormatException('The AI returned no explanation.');
    }
    return text;
  }

  Map<String, dynamic> _transactionObject(Map<String, dynamic> data) {
    final value = data['transaction'] ?? data;
    if (value is! Map) throw const FormatException('Invalid AI response.');
    return Map<String, dynamic>.from(value);
  }

  Future<Map<String, dynamic>> _post(
      String path, Map<String, Object?> body) async {
    final uri = _baseUri == null ? AppConfig.endpoint(path) : _atPath(path);
    if (uri == null) {
      throw StateError(
          'AI proxy is not configured. Start the server and set AI_PROXY_URL.');
    }
    final response = await _client
        .post(uri,
            headers: {'content-type': 'application/json'},
            body: jsonEncode(body))
        .timeout(AppConfig.aiRequestTimeout);
    final decoded = jsonDecode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = decoded is Map ? decoded['error'] : null;
      throw StateError(
          message?.toString() ?? 'AI request failed (${response.statusCode}).');
    }
    if (decoded is! Map) {
      throw const FormatException('Invalid response from AI proxy.');
    }
    return Map<String, dynamic>.from(decoded);
  }

  Uri _atPath(String path) {
    final base = _baseUri!;
    return base.resolve(path.startsWith('/') ? path.substring(1) : path);
  }

  String _today() {
    final now = DateTime.now();
    return '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }
}
