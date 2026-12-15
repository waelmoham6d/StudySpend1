import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartspend/models/spend_category.dart';
import 'package:smartspend/models/transaction_record.dart';
import 'package:smartspend/models/transaction_type.dart';
import 'package:smartspend/screens/transactions/transaction_form_screen.dart';

import 'transaction_support.dart';

const draft = TransactionFormScreen.prefilled(
  amountCents: 15050,
  type: TransactionType.expense,
  category: SpendCategory.food,
  description: 'Lunch',
);

void main() {
  testWidgets('manual creation validates amount and category and saves empty note', (tester) async {
    final store = TestStore();
    await mount(tester, store, form: const TransactionFormScreen());
    await tester.enterText(keyed('amount'), '0.005');
    await touch(tester, keyed('save'));
    expect(find.text(en.invalidAmount), findsOneWidget);
    expect(find.text(en.chooseCategory), findsOneWidget);
    expect(store.inserts, 0);
    await tester.enterText(keyed('amount'), '١٥٠٫٥٠');
    await touch(tester, keyed('category'));
    await touch(tester, keyed('option-food'));
    await touch(tester, keyed('save'));
    expect(store.inserted!.id, isNull);
    expect(store.rows.single.amountCents, 15050);
    expect(store.rows.single.description, isEmpty);
    expect(store.rows.single.date, dateOnly(DateTime.now()));
    expect(find.byType(TransactionFormScreen), findsNothing);
  });

  testWidgets('prefill is reviewed, editable and never auto-saved', (tester) async {
    final store = TestStore();
    final date = DateTime(1875, 1, 2, 14);
    await mount(tester, store, form: TransactionFormScreen.prefilled(
      amountCents: 199, type: TransactionType.income,
      category: SpendCategory.salary, description: 'مرتب', date: date,
    ));
    expect(find.text(en.checkDraft), findsOneWidget);
    expect(find.text('1.99'), findsOneWidget);
    expect(find.text('مرتب'), findsOneWidget);
    expect(find.text(en.formatDate(date)), findsOneWidget);
    expect(store.rows, isEmpty);
    await touch(tester, keyed('date'));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.enterText(keyed('description'), '  راتب\nMarch  ');
    await touch(tester, keyed('save'));
    expect(store.rows.single.description, 'راتب\nMarch');
    expect(store.rows.single.date, dateOnly(date));
    expect(store.rows.single.category, SpendCategory.salary);
  });

  testWidgets('incompatible draft requires choice and type changes reset category', (tester) async {
    final store = TestStore();
    await mount(tester, store, form: const TransactionFormScreen.prefilled(
      amountCents: 100, type: TransactionType.income, category: SpendCategory.food,
    ));
    expect(find.text(en.chooseCategory), findsOneWidget);
    await touch(tester, keyed('save'));
    expect(store.inserts, 0);
    await touch(tester, keyed('category'));
    expect(keyed('option-food'), findsNothing);
    await touch(tester, keyed('option-salary'));
    await touch(tester, keyed('type-expense'));
    expect(find.text('Salary'), findsNothing);
    await touch(tester, keyed('save'));
    expect(store.rows, isEmpty);
    await touch(tester, keyed('category'));
    await touch(tester, keyed('option-food'));
    await touch(tester, keyed('save'));
    expect(store.rows.single.category, SpendCategory.food);
  });

  testWidgets('edit preserves identity, creation time and date', (tester) async {
    final old = sample(17);
    final store = TestStore([old]);
    await mount(tester, store, form: TransactionFormScreen(existing: old));
    await tester.enterText(keyed('amount'), '250.00');
    await touch(tester, keyed('save'));
    expect(store.updates, 1);
    expect(store.inserts, 0);
    final row = store.rows.single;
    expect(row.id, old.id);
    expect(row.createdAt, old.createdAt);
    expect(row.date, old.date);
    expect(row.amountCents, 25000);
  });

  testWidgets('failed write retains data, retry succeeds once', (tester) async {
    final store = TestStore()..failWrite = true;
    await mount(tester, store, form: draft);
    await touch(tester, keyed('save'));
    expect(find.text(en.saveFailed), findsOneWidget);
    expect(find.text('150.50'), findsOneWidget);
    expect(find.text('Lunch'), findsOneWidget);
    expect(find.text(en.saved), findsNothing);
    store.failWrite = false;
    await touch(tester, keyed('save'));
    expect(store.rows.single.amountCents, 15050);
  });

  testWidgets('blocked save rejects repeat taps and back', (tester) async {
    final store = TestStore()..gate = Completer<void>();
    await mount(tester, store, form: draft);
    await tester.tap(keyed('save'));
    await tester.pump();
    await tester.tap(keyed('save'), warnIfMissed: false);
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.byType(TransactionFormScreen), findsOneWidget);
    expect(store.inserts, 1);
    store.gate!.complete();
    await tester.pumpAndSettle();
    expect(store.rows.length, 1);
  });

  testWidgets('after commit and failed reload only refresh is offered', (tester) async {
    final store = TestStore();
    final controller = await mount(tester, store, form: draft);
    store.readFailures = 2;
    await touch(tester, keyed('save'));
    expect(find.byType(TransactionFormScreen), findsNothing);
    expect(find.text(en.refreshAfterWrite), findsOneWidget);
    await controller.refresh();
    expect(controller.transactions.single.description, 'Lunch');
    expect(store.inserts, 1);
  });

  testWidgets('edit deletion cancels, recovers from failure and confirms', (tester) async {
    final store = TestStore([sample(1)]);
    await mount(tester, store, form: TransactionFormScreen(existing: store.rows.single));
    await touch(tester, keyed('delete'));
    await touch(tester, find.text(en.cancel));
    expect(store.deletes, 0);
    store.failWrite = true;
    await touch(tester, keyed('delete'));
    await touch(tester, keyed('confirm-delete'));
    expect(find.text(en.deleteFailed), findsOneWidget);
    expect(store.rows, hasLength(1));
    store.failWrite = false;
    await touch(tester, keyed('delete'));
    await touch(tester, keyed('confirm-delete'));
    expect(store.rows, isEmpty);
    expect(find.byType(TransactionFormScreen), findsNothing);
  });

  testWidgets('discard is requested only for meaningful changes', (tester) async {
    await mount(tester, TestStore(), form: draft);
    await tester.enterText(keyed('amount'), '150.5');
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Launch'), findsOneWidget);
    await touch(tester, find.text('Launch'));
    await tester.enterText(keyed('amount'), '180');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text(en.discardTitle), findsOneWidget);
    await touch(tester, find.text(en.cancel));
    expect(find.text('180'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await touch(tester, find.text(en.discard));
    expect(find.text('Launch'), findsOneWidget);
  });
}
