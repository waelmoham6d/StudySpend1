import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartspend/core/category_style.dart';
import 'package:smartspend/models/spend_category.dart';
import 'package:smartspend/screens/transactions/transaction_form_screen.dart';
import 'package:smartspend/utils/transaction_amount.dart';
import 'package:smartspend/widgets/app_card.dart';
import 'package:smartspend/widgets/empty_state.dart';
import 'package:smartspend/widgets/info_banner.dart';
import 'package:smartspend/widgets/transaction_tile.dart';

import 'transaction_support.dart';

void main() {
  testWidgets('tile uses category style, correct signs, semantic text and tap', (tester) async {
    var tapped = false;
    final rows = examples();
    await mount(tester, TestStore(), body: Column(children: [
      TransactionTile(record: rows.first, onTap: () => tapped = true),
      TransactionTile(record: sample(4, note: '')),
    ]));
    expect(find.byIcon(categoryStyle(SpendCategory.salary).icon), findsOneWidget);
    expect(find.text('+5,000.00 EGP'), findsOneWidget);
    expect(find.text('−200.00 EGP'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Income, Salary, Monthly salary')), findsOneWidget);
    await touch(tester, find.text('Salary'));
    expect(tapped, isTrue);
  });

  testWidgets('card, empty state and banner callbacks stay independent', (tester) async {
    final calls = <String>[];
    await mount(tester, TestStore(), body: Column(children: [
      AppCard(
        margin: const EdgeInsets.all(4),
        onTap: () => calls.add('card'),
        child: const Text('Card'),
      ),
      EmptyState(
        icon: Icons.search, title: 'Empty', message: 'Nothing here',
        actionLabel: 'Reset', onAction: () => calls.add('reset'),
      ),
      for (final kind in BannerKind.values)
        InfoBanner(
          kind: kind, message: kind.name,
          actionLabel: kind == BannerKind.error ? 'Retry' : null,
          onAction: () => calls.add('retry'),
          onDismiss: kind == BannerKind.info ? () => calls.add('close') : null,
        ),
    ]));
    for (final label in ['Card', 'Reset', 'Retry']) {
      await touch(tester, find.text(label));
    }
    await touch(tester, find.byIcon(Icons.close));
    expect(calls, ['card', 'reset', 'retry', 'close']);
  });

  for (final arabic in [true, false]) {
    for (final dark in [true, false]) {
      testWidgets('narrow layout, large text, list & form ar=$arabic dark=$dark',
          (tester) async {
        final s = arabic ? ar : en;
        final row = sample(7, note: 'غداء Lunch ' * 50, cents: maxCents);
        await mount(tester, TestStore([row]),
            arabic: arabic, dark: dark, size: const Size(320, 640), scale: 1.5);
        final context = tester.element(keyed('search'));
        expect(Directionality.of(context), arabic ? TextDirection.rtl : TextDirection.ltr);
        expect(Theme.of(context).brightness, dark ? Brightness.dark : Brightness.light);
        expect(find.text(s.money(maxCents)), findsOneWidget);
        await tester.scrollUntilVisible(find.byType(TransactionTile), 180,
            scrollable: find.byType(Scrollable).first);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await touch(tester, find.byType(TransactionTile));
        expect(find.byType(TransactionFormScreen), findsOneWidget);
        expect(find.text(s.editTransaction), findsOneWidget);
        await tester.enterText(keyed('amount'), '0');
        await tester.scrollUntilVisible(
          keyed('save'),
          120,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.tap(keyed('save'));
        await tester.pumpAndSettle();
        expect(find.text(s.invalidAmount), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
