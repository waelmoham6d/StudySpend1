import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartspend/core/app_strings.dart';
import 'package:smartspend/models/spend_category.dart';
import 'package:smartspend/models/transaction_record.dart';
import 'package:smartspend/models/transaction_type.dart';
import 'package:smartspend/screens/ai/ai_review_dialogs.dart';

void main() {
  testWidgets('edits and selects individual proposals before returning them',
      (tester) async {
    final drafts = [
      TransactionRecord(
          amountCents: 15000,
          type: TransactionType.expense,
          category: SpendCategory.transport,
          date: DateTime(2026, 12, 16),
          description: 'Fuel',
          createdAt: DateTime(2026, 12, 16)),
      TransactionRecord(
          amountCents: 20000,
          type: TransactionType.expense,
          category: SpendCategory.health,
          date: DateTime(2026, 12, 16),
          description: 'Medicine',
          createdAt: DateTime(2026, 12, 16)),
    ];
    List<TransactionRecord>? result;
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: const [AppStringsDelegate()],
      home: Builder(
          builder: (context) => Scaffold(
                  body: TextButton(
                onPressed: () async {
                  result = await showDialog<List<TransactionRecord>>(
                      context: context,
                      builder: (_) => AiBatchReviewDialog(drafts: drafts));
                },
                child: const Text('Open'),
              ))),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('Fuel'), findsOneWidget);
    expect(find.text('Medicine'), findsOneWidget);
    await tester.tap(find.byType(Checkbox).first);
    await tester.tap(find.byTooltip('Edit').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '250');
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(result, isNull);
    await tester.tap(find.text('Save selected'));
    await tester.pumpAndSettle();
    expect(result, hasLength(1));
    expect(result!.single.description, 'Medicine');
    expect(result!.single.amountCents, 25000);
    expect(drafts[1].amountCents, 20000);
  });
}
