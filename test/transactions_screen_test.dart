import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:smartspend/app.dart';
import 'package:smartspend/core/app_settings.dart';
import 'package:smartspend/screens/transactions/transaction_form_screen.dart';
import 'package:smartspend/state/finance_controller.dart';
import 'package:smartspend/widgets/transaction_tile.dart';

import 'transaction_support.dart';

Future<void> swipe(WidgetTester tester, {bool rtl = false}) async {
  final row = find.byKey(const ValueKey<int>(3));
  await tester.ensureVisible(row);
  await tester.pumpAndSettle();
  await tester.drag(row, Offset(rtl ? 360 : -360, 0));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('HomeShell and transactions share one live controller', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(460, 1000);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = TestStore();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AppSettings()..toggleLocale()),
          ChangeNotifierProvider(create: (_) => FinanceController(repository: store)..load()),
        ],
        child: const SmartSpendApp(),
      ),
    );
    await tester.pumpAndSettle();
    await touch(tester, find.text(en.navTransactions));
    await touch(tester, find.text(en.newTransaction));
    await tester.enterText(keyed('amount'), '150.50');
    await touch(tester, keyed('category'));
    await touch(tester, keyed('option-food'));
    await touch(tester, keyed('save'));
    expect(find.text(en.results(1)), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await touch(tester, find.text(en.navDashboard));
    expect(find.text('-150.50 EGP'), findsOneWidget);
    expect(store.inserts, 1);
  });

  testWidgets('day headers, order and initial filtered amounts', (tester) async {
    await mount(tester, TestStore(examples()));
    expect(find.text('5 October 2026'), findsOneWidget);
    expect(find.text('1 October 2026'), findsOneWidget);
    expect(tester.widgetList<TransactionTile>(find.byType(TransactionTile))
        .map((tile) => tile.record.id), [3, 2, 1]);
    expect(find.text(en.results(3)), findsOneWidget);
    expect(find.text('300.00 EGP'), findsOneWidget);
    expect(find.text('5,000.00 EGP'), findsOneWidget);
  });

  testWidgets('live search combines with type and category, clears and resets', (tester) async {
    final store = TestStore(examples());
    await mount(tester, store);
    await touch(tester, keyed('type-expense'));
    expect(find.text(en.results(2)), findsOneWidget);
    await touch(tester, keyed('category-filter'));
    expect(keyed('option-salary'), findsNothing);
    await touch(tester, keyed('option-food'));
    await tester.enterText(keyed('search'), '  lUnCh ');
    await tester.pumpAndSettle();
    expect(find.text('Lunch with friends'), findsOneWidget);
    expect(find.text('200.00 EGP'), findsOneWidget);
    expect(find.text('0.00 EGP'), findsOneWidget);
    expect(find.text(en.results(1)), findsOneWidget);
    await tester.enterText(keyed('search'), 'absent');
    await tester.pumpAndSettle();
    expect(find.text(en.noResults), findsOneWidget);
    expect(find.text('0.00 EGP'), findsNWidgets(2));
    await touch(tester, find.byTooltip(en.clearSearch));
    await touch(tester, keyed('type-income'));
    expect(find.text(en.allCategories), findsOneWidget);
    expect(find.text('Monthly salary'), findsOneWidget);
    expect(find.text(en.results(1)), findsOneWidget);
    await touch(tester, keyed('reset'));
    expect(find.text(en.results(3)), findsOneWidget);
    expect(find.text('300.00 EGP'), findsOneWidget);
    expect(store.reads, 1);
  });

  testWidgets('Arabic text and category ID both match', (tester) async {
    await mount(tester, TestStore([sample(1, note: 'غداء مع الأصدقاء')]), arabic: true);
    for (final query in ['غداء', 'FoOd']) {
      await tester.enterText(keyed('search'), query);
      await tester.pumpAndSettle();
      expect(find.text('غداء مع الأصدقاء'), findsOneWidget);
      expect(find.text(ar.results(1)), findsOneWidget);
    }
  });

  testWidgets('picker result, cancellation, independent removal and both boundaries', (tester) async {
    await mount(tester, TestStore(examples()));
    Future<void> pick(DateTimeRange? result) async {
      await touch(tester, keyed('date-filter'));
      final picker = find.byType(DateRangePickerDialog);
      expect(picker, findsOneWidget);
      Navigator.of(tester.element(picker)).pop<DateTimeRange>(result);
      await tester.pumpAndSettle();
    }

    final first = DateTime(2026, 10, 1);
    final last = DateTime(2026, 10, 5);
    await pick(DateTimeRange(start: first, end: last));
    expect(find.text(en.results(3)), findsOneWidget);
    await pick(DateTimeRange(start: last, end: last));
    expect(find.text(en.results(2)), findsOneWidget);
    await pick(null);
    expect(find.text(en.results(2)), findsOneWidget);
    await touch(tester, keyed('category-filter'));
    await touch(tester, keyed('option-salary'));
    expect(find.text(en.changeFilters), findsOneWidget);
    await touch(tester, find.byTooltip(en.clearDates));
    expect(find.text(en.results(1)), findsOneWidget);
    await touch(tester, find.byTooltip(en.clearCategory));
    expect(find.text(en.results(3)), findsOneWidget);
  });

  testWidgets('loading, recoverable failure and true empty state open create mode', (tester) async {
    final store = TestStore()..readFailures = 1;
    final controller = await mount(tester, store, load: false);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text(en.noTransactions), findsNothing);
    await controller.load();
    await tester.pumpAndSettle();
    expect(find.text(en.errorBody), findsOneWidget);
    expect(find.textContaining('private'), findsNothing);
    await touch(tester, find.text(en.retry));
    expect(find.text(en.noTransactions), findsOneWidget);
    await touch(tester, find.text(en.newTransaction));
    expect(tester.widget<TransactionFormScreen>(find.byType(TransactionFormScreen)).existing, isNull);
  });

  testWidgets('edit lunch and delete transport update totals without duplicates', (tester) async {
    final store = TestStore(examples());
    await mount(tester, store);
    await touch(tester, find.text('Lunch with friends'));
    expect(find.text(en.editTransaction), findsOneWidget);
    await tester.enterText(keyed('amount'), '250');
    await touch(tester, keyed('save'));
    expect(store.rows.length, 3);
    expect(store.rows[1].id, 2);
    expect(find.text('350.00 EGP'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await swipe(tester);
    expect(find.text(en.confirmDelete), findsOneWidget);
    await touch(tester, keyed('confirm-delete'));
    expect(store.deletes, 1);
    expect(find.text(en.results(2)), findsOneWidget);
    expect(find.text('250.00 EGP'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('swipe cancellation and failed deletion preserve row', (tester) async {
    final store = TestStore(examples());
    await mount(tester, store);
    await swipe(tester);
    await touch(tester, find.text(en.cancel));
    expect(store.deletes, 0);
    store.failWrite = true;
    await swipe(tester);
    await touch(tester, keyed('confirm-delete'));
    expect(find.text(en.deleteFailed), findsOneWidget);
    expect(store.rows.length, 3);
    expect(find.text('Transportation'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('RTL uses the opposite swipe direction', (tester) async {
    final store = TestStore(examples());
    await mount(tester, store, arabic: true);
    await swipe(tester, rtl: true);
    expect(find.text(ar.confirmDelete), findsOneWidget);
    await touch(tester, keyed('confirm-delete'));
    expect(store.rows.map((row) => row.id), [1, 2]);
  });
}
