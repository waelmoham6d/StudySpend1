# Team handover

## Current handover status

The delivered source has not been compiled or installed. The [recorded attempt](MEMBER2_TEST_REPORT.md) was blocked before any Flutter command started. The following steps are for a provisioned runner. Check the wrapper files before the APK step and restore missing items in the disposable runner copy if needed. Keep the debug artifact private.

## External Android build

Use an approved isolated Flutter Android runner. Keep source private and do not submit it to an external service without authorization. Extract the archive once, then enter the folder containing pubspec.yaml. The lockfile requires Dart >=3.13.0 <4.0.0 and Flutter >=3.44.0. Select a Flutter distribution satisfying both. The original Android build targets Java 17, AGP 9.1.0 and Gradle 9.3.1. Use a compatible Android SDK and JDK. No AI key, proxy or server is required for Transactions.

Run the following in a Bash runner. Save the full logs. Stop on any failing command and address diagnostics in the runner copy.

```bash
set -euo pipefail
cd StudySpend1-mainnn
flutter --version
flutter doctor -v
flutter pub get
dart format lib/core/app_strings.dart lib/data/transaction_repository.dart lib/state/finance_controller.dart lib/utils/transaction_amount.dart lib/screens/transactions lib/widgets test/transaction*.dart
flutter analyze
flutter test --reporter expanded
flutter build apk --debug
test -s build/app/outputs/flutter-apk/app-debug.apk
cp build/app/outputs/flutter-apk/app-debug.apk SmartSpend_Member2_Debug.apk
```

If starting inside the project root, omit the cd line. Keep formatting changes in the runner copy for review. The baseline excludes generated Gradle wrapper binaries and local.properties. If wrapper restoration is required, use the runner's Gradle 9.3.1 in a temporary empty directory with an empty settings.gradle, run `gradle wrapper --gradle-version 9.3.1 --distribution-type all`, and bring only missing gradlew, gradlew.bat and gradle/wrapper/gradle-wrapper.jar into android/ in the runner copy. Keep the existing wrapper properties and build files. Do not scaffold over the source.

Retain the debug APK as a private build artifact. On a clean test emulator only, run `adb devices`, then `adb -s EMULATOR_SERIAL install SmartSpend_Member2_Debug.apk` with the listed serial. Do not replace a personal installation. Launch SmartSpend and open Transactions, the second tab. Follow [the manual checklist](MEMBER2_MANUAL_TEST_CHECKLIST.md). To check persistence, use `adb -s EMULATOR_SERIAL shell am force-stop com.smartspend.smartspend`, then reopen without uninstalling. No APK has been generated in this session.

## Member 3

Import the widgets from `package:smartspend/widgets/`. Dashboard can watch the current provider and use one tile per recent record. Keep navigation in the parent.

```dart
final recent = context.watch<FinanceController>().dashboardSummary().recentTransactions;
return Column(
  children: [
    for (final record in recent)
      TransactionTile(
        record: record,
        onTap: () => Navigator.of(context).push<bool>(
          MaterialPageRoute<bool>(
            builder: (_) => TransactionFormScreen(existing: record),
          ),
        ),
      ),
  ],
);
```

The example needs Material, provider, FinanceController, TransactionTile and TransactionFormScreen. Use `AppCard(child: ...)` with optional padding, margin and onTap for summaries. Use `EmptyState(icon: ..., title: ..., message: ..., actionLabel: ..., onAction: ...)` and `InfoBanner(message: ..., kind: BannerKind.warning)` for localized states. Disable new demo writes during load, existing writes or an unresolved error. If addBatch reports CommittedRefreshException, refresh the controller and never repeat that batch automatically.

## Member 4

Use [the exact prefill example](MEMBER2_AI_INTEGRATION.md). No AI code was added. Verify both routes share the existing provider above MaterialApp. Recheck the original Android toolchain before release.

## Later merge, owner only

Use the [file list](MEMBER2_IMPLEMENTATION_REPORT.md) and [tests](MEMBER2_TEST_REPORT.md). On the team's up-to-date main, create or switch to `feature/transactions-ui`. Transfer the seven new Dart sources, five test files, docs/member2 and the four modified files. Compare app_strings, finance_controller and transaction_repository against the current team version line by line. Preserve concurrent changes, including any new translations, budget logic or repository methods. Keep the existing TransactionsScreen constructor. Do not replace the whole team tree or stage build products.

After approval and successful checks, review the staged diff and commit only the listed paths on the feature branch. Then push that branch and open a PR targeting main with the check logs and actual Android evidence. No branch, commit, push, PR or CI workflow was created here.
