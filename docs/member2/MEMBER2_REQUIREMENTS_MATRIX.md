# Member 2 traceability

## Verification follow-up

The full suite launch returned WinError 2 before Flutter started. All app rows remain unverified on device. The [desktop evidence](evidence/sqlite.txt) covers storage constraints, contention, rollback and reopen only. No UI requirement has been promoted to PASSED. See [command evidence](evidence/commands.txt).

Source references are relative to lib/. Tests are in test/. IMPLEMENTED describes source coverage only. Each automated Flutter case below is NOT RUN. All device checks require manual verification.

| TEAM_PLAN section 4 Member 2 | File and implementation | Test or verification | Status |
|---|---|---|---|
| 1. Themed shared card | widgets/app_card.dart · AppCard | transaction_widgets_test · card callbacks | IMPLEMENTED |
| 1. Reusable transaction row | widgets/transaction_tile.dart · TransactionTile | transaction_widgets_test · signs, semantics and tap | IMPLEMENTED |
| 1. Empty and filtered states | widgets/empty_state.dart · EmptyState | transactions_screen_test · empty, search, date | IMPLEMENTED |
| 1. Information and error messages | widgets/info_banner.dart · InfoBanner | transaction_widgets_test · four kinds, actions | IMPLEMENTED |
| 2. Newest first, daily headings | screens/transactions/transactions_screen.dart · startsDay and _row | transaction_logic_test · ordering and ties | IMPLEMENTED |
| 2. Quick search and category ID | transactions_screen.dart · _query and FinanceCalculator.filter | transactions_screen_test · English and Arabic search | IMPLEMENTED |
| 2. Type filter | transaction_controls.dart · TypeChoices | transactions_screen_test · income, expense and reset | IMPLEMENTED |
| 2. Category filter | transaction_controls.dart · pickCategory and SpendCategory.forType | transactions_screen_test · compatible choices | IMPLEMENTED |
| 2. Date interval and combined filters | transactions_screen.dart · _pickRange, _filters, _reset | transactions_screen_test · scoped date result and cancellation, manual picker gestures | IMPLEMENTED |
| 2. Filtered income, expenses and count | transactions_screen.dart · _Totals and results | transactions_screen_test · live totals and edits | IMPLEMENTED |
| 2. Confirmed swipe | transactions_screen.dart · _delete, transaction_controls.dart · confirmDeletion | transactions_screen_test · RTL, cancel, failure and success | IMPLEMENTED |
| 3. Amount and required validation | utils/transaction_amount.dart · parseAmountCents, fitsTotal | transaction_logic_test · digits, precision and bounds | IMPLEMENTED |
| 3. Type, category icons and compatibility | transaction_form_screen.dart · TypeChoices and pickCategory | transaction_form_screen_test · incompatible draft | IMPLEMENTED |
| 3. Date and optional description | transaction_form_screen.dart · _pickDate and _submit | transaction_form_screen_test · historical date and multiline note | IMPLEMENTED |
| 3. Localized feedback | core/app_strings.dart · AppStrings | transaction_widgets_test · invalid amount in both languages | IMPLEMENTED |
| 3. Create, edit, delete | transaction_form_screen.dart · _submit and _leave | transaction_form_screen_test · identity, cancellation, duplicate prevention, failed writes | IMPLEMENTED |
| 3. AI review | transaction_form_screen.dart · TransactionFormScreen.prefilled | transaction_form_screen_test · draft review | IMPLEMENTED |
| 4. Loading, empty and error | transactions_screen.dart · build and refresh | transactions_screen_test · error, retry and no matches | IMPLEMENTED |
| 4. RTL, LTR, light, dark | AppTheme, AppStrings and directional layouts | transaction_widgets_test · four 320 × 640 scenarios, 1.5× text | IMPLEMENTED |
| Shared data and offline persistence | state/finance_controller.dart · _write, data/transaction_repository.dart · CRUD | transaction_logic_test · failed reload, transactions_screen_test · HomeShell, Android restart checklist | IMPLEMENTED / MANUAL VERIFICATION REQUIRED |
| PR targeting main | feature/transactions-ui | Later owner handover only | NOT RUN by explicit instruction |

The team definition of done also requires Android persistence after restart and a PR. Neither milestone is certified here.
