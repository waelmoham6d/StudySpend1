import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:smartspend/models/spend_category.dart';
import 'package:smartspend/models/transaction_type.dart';
import 'package:smartspend/screens/ai/ai_extraction.dart';
import 'package:smartspend/screens/ai/ai_service.dart';

void main() {
  group('AiExtraction', () {
    test('parses a valid expense and normalizes its date', () {
      final result = AiExtraction.fromJson({
        'amount': 150.25,
        'type': 'expense',
        'category': 'transport',
        'date': '2026-12-10',
        'description': 'Gas',
      });

      expect(result.amountCents, 15025);
      expect(result.type, TransactionType.expense);
      expect(result.category, SpendCategory.transport);
      expect(result.date, DateTime(2026, 12, 10));
      expect(result.description, 'Gas');
    });

    test('rejects missing or invalid amounts', () {
      expect(
        () => AiExtraction.fromJson({'type': 'expense', 'category': 'food'}),
        throwsFormatException,
      );
      expect(
        () => AiExtraction.fromJson(
            {'amount': 0, 'type': 'expense', 'category': 'food'}),
        throwsFormatException,
      );
    });

    test('rejects a category incompatible with the transaction type', () {
      expect(
        () => AiExtraction.fromJson({
          'amount': 20,
          'type': 'expense',
          'category': 'salary',
        }),
        throwsFormatException,
      );
    });
  });

  group('AiService', () {
    test('posts text to the batch endpoint and parses separate proposals',
        () async {
      final client = _FakeClient((request) async {
        expect(request.url.path, '/api/extract-batch');
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['text'], 'صرفت ١٥٠ جنيه بنزين و٢٠٠ جنيه علاج');
        expect(body['current_date'], matches(RegExp(r'^\d{4}-\d{2}-\d{2}$')));
        return http.Response(
            jsonEncode({
              'transactions': [
                {
                  'amount': 150,
                  'type': 'expense',
                  'category': 'transport',
                  'date': '2026-12-14',
                  'description': 'بنزين',
                },
                {
                  'amount': 200,
                  'type': 'expense',
                  'category': 'health',
                  'date': '2026-12-14',
                  'description': 'علاج',
                }
              ],
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'});
      });
      final result = await AiService(
        client: client,
        baseUri: Uri.parse('http://localhost:8787'),
      ).extractText('  صرفت ١٥٠ جنيه بنزين و٢٠٠ جنيه علاج  ');

      expect(result.map((e) => e.amountCents), [15000, 20000]);
      expect(result.map((e) => e.category),
          [SpendCategory.transport, SpendCategory.health]);
      expect(client.requests, 1);
    });

    test('rejects an invalid batch without silently dropping entries',
        () async {
      final client = _FakeClient((_) async => http.Response(
          jsonEncode({
            'transactions': [
              {'amount': 20, 'type': 'expense', 'category': 'food'},
              {}
            ],
          }),
          200));
      final service = AiService(
          client: client, baseUri: Uri.parse('http://localhost:8787'));
      await expectLater(
          service.extractText('two expenses'), throwsFormatException);
    });

    test('sends receipt bytes as base64', () async {
      final client = _FakeClient((request) async {
        expect(request.url.path, '/api/extract-receipt');
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['image_base64'], base64Encode([1, 2, 3]));
        expect(body['mime_type'], 'image/jpeg');
        return http.Response(
            jsonEncode({
              'transaction': {
                'amount': 15,
                'type': 'expense',
                'category': 'food',
                'date': '2026-12-14',
                'description': 'Cafe',
              },
            }),
            200);
      });
      final result = await AiService(
        client: client,
        baseUri: Uri.parse('http://localhost:8787'),
      ).extractReceipt([1, 2, 3], 'image/jpeg');

      expect(result.amountCents, 1500);
    });
  });
}

class _FakeClient extends http.BaseClient {
  _FakeClient(this.respond);

  final Future<http.Response> Function(http.Request request) respond;
  int requests = 0;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    requests++;
    final response = await respond(request as http.Request);
    return http.StreamedResponse(
        Stream.value(response.bodyBytes), response.statusCode,
        headers: response.headers, request: request);
  }
}
