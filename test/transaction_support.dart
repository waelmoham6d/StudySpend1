import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:smartspend/core/app_strings.dart';
import 'package:smartspend/core/app_theme.dart';
import 'package:smartspend/data/transaction_repository.dart';
import 'package:smartspend/models/spend_category.dart';
import 'package:smartspend/models/transaction_record.dart';
import 'package:smartspend/models/transaction_type.dart';
import 'package:smartspend/screens/transactions/transactions_screen.dart';
import 'package:smartspend/state/finance_controller.dart';

const en = AppStrings(Locale('en'));
const ar = AppStrings(Locale('ar'));

TransactionRecord sample(
  int id, {
  int cents = 20000,
  int day = 5,
  String note = 'Lunch with friends',
  SpendCategory category = SpendCategory.food,
  TransactionType type = TransactionType.expense,
}) => TransactionRecord(
  id: id,
  amountCents: cents,
  type: type,
  category: category,
  date: DateTime(2026, 10, day),
  description: note,
  createdAt: DateTime(2026, 10, day, 12),
);

List<TransactionRecord> examples() => [
  sample(1, cents: 500000, day: 1, note: 'Monthly salary',
      category: SpendCategory.salary, type: TransactionType.income),
  sample(2),
  sample(3, cents: 10000, note: 'Transportation', category: SpendCategory.transport),
];

class TestStore extends TransactionRepository {
  TestStore([Iterable<TransactionRecord> initial = const []])
      : rows = initial.toList();

  final List<TransactionRecord> rows;
  int reads = 0;
  int readFailures = 0;
  int inserts = 0;
  int updates = 0;
  int deletes = 0;
  bool failWrite = false;
  Completer<void>? gate;
  TransactionRecord? inserted;

  @override
  Future<List<TransactionRecord>> getAll() async {
    reads++;
    if (readFailures > 0) {
      readFailures--;
      throw StateError('private database error');
    }
    return rows.toList();
  }

  @override
  Future<int?> getMonthlyBudgetCents() async => null;

  Future<void> _wait() async {
    if (gate != null) await gate!.future;
    if (failWrite) throw StateError('private database error');
  }

  @override
  Future<int> insert(TransactionRecord record) async {
    inserts++;
    await _wait();
    inserted = record;
    final id = 1000 + inserts;
    rows.add(record.copyWith(id: id));
    return id;
  }

  @override
  Future<void> update(TransactionRecord record) async {
    updates++;
    await _wait();
    rows[rows.indexWhere((item) => item.id == record.id)] = record;
  }

  @override
  Future<void> delete(int id) async {
    deletes++;
    await _wait();
    rows.removeWhere((item) => item.id == id);
  }
}

Finder keyed(String key) => find.byKey(ValueKey(key));

Future<void> touch(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<FinanceController> mount(
  WidgetTester tester,
  TestStore store, {
  Widget body = const TransactionsScreen(),
  Widget? form,
  bool load = true,
  bool arabic = false,
  bool dark = false,
  double scale = 1,
  Size size = const Size(460, 1100),
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final controller = FinanceController(repository: store);
  addTearDown(controller.dispose);
  if (load) await controller.load();
  await tester.pumpWidget(
    ChangeNotifierProvider.value(
      value: controller,
      child: MaterialApp(
        locale: arabic ? ar.locale : en.locale,
        supportedLocales: [ar.locale, en.locale],
        localizationsDelegates: const [
          AppStringsDelegate(),
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        theme: dark ? AppTheme.dark() : AppTheme.light(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: Scaffold(
          body: form == null
              ? body
              : Builder(builder: (context) => TextButton(
                    onPressed: () => Navigator.push<bool>(
                      context, MaterialPageRoute<bool>(builder: (_) => form),
                    ),
                    child: const Text('Launch'),
                  )),
        ),
      ),
    ),
  );
  if (load) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump();
  }
  if (form != null) await touch(tester, find.text('Launch'));
  return controller;
}
