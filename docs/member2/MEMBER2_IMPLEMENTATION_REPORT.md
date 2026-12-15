# SmartSpend · Transactions and search

## Verification follow-up · 15 December 2026

The implementation described below is preserved. The subsequent build attempt could not start Flutter or Dart. A new independent desktop SQL check exercised rollback, lock rejection and reopening. See the [test report and logs](MEMBER2_TEST_REPORT.md). The original file counts below refer to the implementation pass. This follow-up only changes files under docs/member2.

**IMPLEMENTED in source • Android verification pending**

## Starting point

The 49 files in the original extracted StudySpend1-mainnn directory matched the local StudySpend1-main.zip byte for byte. Direct download of the attached ZIP failed DNS resolution. The matching local archive has the same name stem and size (56,176 bytes) and Git archive comment 2b61ab455f982495825eac36c85fa1e9ef752a6b. Its identity with the remote attachment could not be independently hashed. Downloads was read-only. The change set was prepared in the writable workspace and combined with the original files into a single-root archive. The source directory was left intact.

The baseline contained the app shell, four destinations, theme, settings, translations, models, SQLite, calculator and a Provider controller. Transactions was a placeholder. README also describes planned Dashboard, Insights, notifications and AI capabilities which were not implemented in this task. No dependency, schema, theme, Android, navigation, original test or team plan changes.

## The four modified files

| File | Change and reason |
|---|---|
| `lib/screens/transactions/transactions_screen.dart` | Replaced the Member 2 placeholder. Kept the const constructor and HomeShell scaffold. |
| `lib/core/app_strings.dart` | Added bilingual actions, validation, status messages, result count and confirmations. Kept EGP formatting and all existing translations. |
| `lib/state/finance_controller.dart` | Guards overlapping reads and writes and checks aggregate capacity. Retries only a failed read after commit. Exposes a distinct committed-but-refresh-failed exception and suppresses notifications after disposal. |
| `lib/data/transaction_repository.dart` | Check affected-row counts on update and delete. A missing ID must not look like a successful change. Same signatures and SQL schema. |

## Added source

| File | Purpose |
|---|---|
| `lib/widgets/app_card.dart` | Themed surface with adjustable insets and optional ink response. |
| `lib/widgets/transaction_tile.dart` | Category, clipped note, signed amount, full accessible label and optional callback. |
| `lib/widgets/empty_state.dart` | Generic icon, title, explanation and optional button. |
| `lib/widgets/info_banner.dart` | Four semantic message styles with actions and dismissal. |
| `lib/screens/transactions/transaction_controls.dart` | Shared type choices, category sheet, delete confirmation and messages. |
| `lib/screens/transactions/transaction_form_screen.dart` | Create, edit, draft review, validation, discard and save/delete lifecycle. |
| `lib/utils/transaction_amount.dart` | Decimal parser, exact editable string and checked remaining capacity. |

The five added files under `test/` are listed in [the test report](MEMBER2_TEST_REPORT.md). This folder contains seven Member 2 guides and [the checkpoint](CHECKPOINT.md).

## Data flow and integrity

1. The app already loads FinanceController via Provider above MaterialApp. TransactionsScreen watches it. Search text, type, category and date range are local UI state. Typing triggers no SQLite reads.
2. FinanceCalculator.filter returns a sorted copy using date, then creation timestamp, then ID descending. startsDay compares adjacent calendar dates. A sliver builds rows on demand. The same filtered rows feed the count and both totalForType calls. Filters remain in place after editing, so a changed row can legitimately move or disappear.
3. The form accepts whole pounds or one to two decimal places. Western, Arabic-Indic and Persian digits are accepted with one dot, comma or Arabic decimal mark. Grouping, signs, exponents, missing whole digits and ambiguous precision are rejected. Parsing checks BigInt before conversion. Both a single value and the sum for each type are capped at 9,223,372,036,854,775,807 cents (92,233,720,368,547,758.07 EGP) for native Android SQLite. Edits exclude the replaced ID. An oversized legacy total shows a warning.
4. New records use a null ID. Editing keeps ID and createdAt. Dates are local calendar days in years 1000–9999 because the existing isoDate function writes an unpadded year. The default is today and Expense, with explicit category selection. Incompatible draft categories are cleared.
5. Only FinanceController invokes repository writes. On success it reads again, retries that read once on failure and notifies all listeners. A second read failure marks the list unavailable, blocks further writes and closes the submitted form with a refresh warning. Retry only reloads. A rejected write leaves the form or row in place. This relies on normal sqflite completion semantics. No new cross-process idempotency or synchronization protocol was added.
6. Dismissible uses a persisted ID and end-to-start direction. The confirmation callback returns false even after success. Provider owns removal so there is no second optimistic dismissal. Editing also exposes confirmed deletion without a gesture.

## Review outcome

The source review covered the public APIs, Provider placement, integer limits, compatible category changes, inclusive normalized dates, immutable grouping, mounted checks, keyboard scrolling, semantic labels and duplicate submission guards. A retry after an initial load failure now keeps the loading indicator visible until data arrives. External analysis, rendering and Android persistence still require execution. See [handover](MEMBER2_HANDOVER.md).
