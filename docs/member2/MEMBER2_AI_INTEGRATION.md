# Member 4 · Open a transaction draft

**Verification status.** The API example reflects the preserved source. Draft presentation, editing and no automatic saving still require execution. [The test process](evidence/commands.txt) did not start.

Call this helper from an existing SmartSpend screen below the app's Provider scope. Give it validated, typed extraction output. Amounts are integer cents. Use `parseAmountCents` from `lib/utils/transaction_amount.dart` when the source is a decimal string. Leave uncertain fields null and ask the user to review them.

```dart
import 'package:flutter/material.dart';
import 'package:smartspend/models/spend_category.dart';
import 'package:smartspend/models/transaction_type.dart';
import 'package:smartspend/screens/transactions/transaction_form_screen.dart';

Future<bool> reviewExtraction(
  BuildContext context, {
  int? amountCents,
  TransactionType? type,
  SpendCategory? category,
  DateTime? date,
  String? description,
}) async {
  final committed = await Navigator.of(context).push<bool>(
    MaterialPageRoute<bool>(
      builder: (_) => TransactionFormScreen.prefilled(
        amountCents: amountCents,
        type: type,
        category: category,
        date: date,
        description: description,
      ),
    ),
  );
  return committed == true;
}
```

Example inside an async button handler, after checking `context.mounted` if extraction was asynchronous

```dart
await reviewExtraction(
  context,
  amountCents: 15050,
  type: TransactionType.expense,
  category: SpendCategory.food,
  date: DateTime(2026, 10, 5),
  description: 'غداء مع الأصدقاء',
);
```

This opens a draft for 150.50 EGP. No write occurs until the user presses Save and validation passes. The default type is Expense and the default date is today. Incompatible category/type pairs require a new selection. The user can edit every field.

The form owns `FinanceController.add`. Never call add again from the AI screen, including after a refresh warning. True means the write committed. False or null means no committed change was returned. If the controller reports an error after commit, retry `refresh()` only. The manual and edit constructors are `const TransactionFormScreen()` and `TransactionFormScreen(existing: persistedRecord)`. No AI service, credentials or networking are needed to open this form.
