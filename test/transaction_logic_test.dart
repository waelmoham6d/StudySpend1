import 'package:flutter_test/flutter_test.dart';
import 'package:smartspend/models/spend_category.dart';
import 'package:smartspend/models/transaction_type.dart';
import 'package:smartspend/screens/transactions/transactions_screen.dart';
import 'package:smartspend/state/finance_controller.dart';
import 'package:smartspend/utils/finance_calculator.dart';
import 'package:smartspend/utils/transaction_amount.dart';

import 'transaction_support.dart';

void main() {
  test('exact cents, scripts, whitespace and native boundaries', () {
    for (final item in {
      '150': 15000, '150.50': 15050, '0.01': 1, '  ١٥٠٫٥٠ ': 15050,
      '۰۱۲,۳': 1230, '000.09': 9, '92233720368547758.07': maxCents,
    }.entries) {
      expect(parseAmountCents(item.key), item.value, reason: item.key);
      expect(parseAmountCents(editableAmount(item.value)), item.value);
    }
  });

  test('rejects malformed, grouped, negative, zero and oversized inputs', () {
    for (final text in [
      '', ' ', '-1', '+1', '0', '0.00', '١٫٢٣٤', '1.234', '.5', '2.',
      '٣٫٢.١', '1,000', '1 2', '1e2', '1EGP', '١٬٠٠٠', 'NaN',
      '92233720368547758.08', '9' * 200,
    ]) {
      expect(parseAmountCents(text), isNull, reason: text);
    }
  });

  test('calendar runs, immutable ordering, ties, inclusive search and totals', () {
    final source = examples();
    final rows = FinanceCalculator.filter(source);
    expect(rows.map((row) => row.id), [3, 2, 1]);
    expect(source.first.id, 1);
    expect([for (var i = 0; i < rows.length; i++) startsDay(rows, i)],
        [true, false, true]);
    final matches = FinanceCalculator.filter(source,
        type: TransactionType.expense, category: SpendCategory.food,
        from: DateTime(2026, 10, 5, 17), to: DateTime(2026, 10, 5, 22),
        query: '  fOoD ');
    expect(matches.single.id, 2);
    expect(FinanceCalculator.totalForType(matches, TransactionType.expense), 20000);
    expect(FinanceCalculator.totalForType(matches, TransactionType.income), 0);
    expect(SpendCategory.forType(TransactionType.income),
        [SpendCategory.salary, SpendCategory.freelance, SpendCategory.gift, SpendCategory.other]);
    expect(SpendCategory.salary.supports(TransactionType.expense), isFalse);
  });

  test('total guard includes all dates but excludes the edited row', () async {
    final store = TestStore([sample(1, cents: maxCents)]);
    final controller = FinanceController(repository: store);
    addTearDown(controller.dispose);
    await controller.load();
    await expectLater(controller.add(sample(2, cents: 1)), throwsRangeError);
    expect(store.inserts, 0);
    await controller.update(sample(1, cents: maxCents));
    expect(store.updates, 1);
    expect(fitsTotal([sample(1, cents: maxCents), sample(2)], TransactionType.expense), isFalse);
  });

  test('committed insert retries only the read after a transient fault', () async {
    final store = TestStore();
    final controller = FinanceController(repository: store);
    addTearDown(controller.dispose);
    await controller.load();
    store.readFailures = 1;
    await controller.add(sample(1));
    expect(store.inserts, 1);
    expect(store.reads, 3);
    expect(controller.transactions.single.id, 1001);
    expect(controller.error, isNull);
  });

  test('persistent reload failure blocks a duplicate until read reconciliation', () async {
    final store = TestStore();
    final controller = FinanceController(repository: store);
    addTearDown(controller.dispose);
    await controller.load();
    store.readFailures = 2;
    await expectLater(controller.add(sample(1)), throwsA(isA<CommittedRefreshException>()));
    expect(controller.error, isNotNull);
    await expectLater(controller.add(sample(1)), throwsStateError);
    await controller.refresh();
    expect(store.inserts, 1);
    expect(controller.transactions.single.id, store.rows.single.id);
    expect(controller.error, isNull);
  });
}
