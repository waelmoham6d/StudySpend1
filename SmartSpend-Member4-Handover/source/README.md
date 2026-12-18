# SmartSpend

A modern, Arabic-friendly (**RTL**) personal expense tracker built with **Flutter** and **Material 3** for a university Mobile Application Development course.

## Overview

**SmartSpend** helps users track daily income and expenses in Egyptian Pounds (**EGP**) with a fast, offline-first SQLite core and practical AI assistance:

- **Core Expense Tracker:** Local SQLite persistence (`sqflite`), 12 income/expense categories, search & filters, 6-month spending chart, and deterministic monthly insights.
- **Monthly Budget & Local Notifications:** Optional monthly spending limit with progress tracking, budget alerts (80% / 100%), and daily logging reminders (`flutter_local_notifications`).
- **AI Quick Add (Text, Voice & Receipt Scan):**
  - Natural text input in Egyptian Arabic or English (e.g., *"صرفت 150 جنيه بنزين امبارح"*).
  - Voice input via `speech_to_text`.
  - Text and voice can propose multiple transactions for individual review and selection.
  - Receipt scanning via `image_picker` + Gemini Vision.
  - Every AI result opens in an editable confirmation form before saving.

### Key Engineering Principles

- **Deterministic Money Math:** All totals, balances, comparisons, and budget ratios are computed locally in Dart (`FinanceCalculator`) using integer cents (`amount_cents`). The LLM never performs financial calculations.
- **No API Keys in the App:** Flutter communicates only with a lightweight Node.js proxy (`AI_PROXY_URL`) that keeps the LLM key server-side.
- **Offline-First & Graceful Degradation:** If the AI proxy is offline or quota is exhausted, manual tracking, search, filters, budgets, notifications, and local insights continue to work normally.

---

## Tech Stack

- **Framework:** Flutter (Material 3, Arabic RTL / English LTR, Light & Dark themes)
- **Theme Palette:** Modern Indigo & Coral (`#4F46E5`, `#7C3AED`, `#10B981`, `#E11D48` / `#FB7185`)
- **State Management:** `provider` (`ChangeNotifier`)
- **Local Storage:** `sqflite` (SQLite)
- **Charts:** `fl_chart`
- **AI Backend:** Lightweight Node.js proxy + Google AI Studio (Gemini Flash free tier)

---

## Project Structure

```text
lib/
├─ main.dart                        # App entry point & providers
├─ app.dart                         # MaterialApp, themes & localization
├─ config/app_config.dart           # AI proxy URL & timeout config
├─ core/
│  ├─ app_colors.dart               # Modern Indigo & Coral palette
│  ├─ app_settings.dart             # Language (AR/EN) & Theme (Light/Dark)
│  ├─ app_strings.dart              # Bilingual strings & EGP formatting
│  ├─ app_theme.dart                # Material 3 light & dark themes
│  └─ category_style.dart           # Category icons & colors
├─ models/                          # Transaction, Category, Summary & Budget models
├─ data/                            # SQLite schema & TransactionRepository
├─ utils/finance_calculator.dart    # Deterministic financial calculations
├─ state/finance_controller.dart    # ChangeNotifier app state
└─ screens/
   ├─ home_shell.dart               # 4-tab navigation shell
   ├─ dashboard/                    # Member 3
   ├─ transactions/                 # Member 2
   ├─ ai/                           # Member 4
   └─ insights/                     # Member 3
test/
├─ finance_calculator_test.dart     # Unit tests for financial calculations
└─ widget_test.dart                 # Settings & localization tests
```

---

## Team Plan

See [TEAM_PLAN.md](TEAM_PLAN.md) for the full 4-member task breakdown, Git branch workflow, and demo checklist:

1. **Member 1 (`main`):** Project setup, SQLite database, models, `FinanceCalculator`, `FinanceController`, Modern Indigo & Coral theme, AR/EN & Light/Dark toggles, `HomeShell`, and core tests. *(Completed)*
2. **Member 2 (`feature/transactions-ui`):** Transactions list, search bar, filters, add/edit form, swipe-to-delete, and shared UI widgets.
3. **Member 3 (`feature/dashboard-insights-notifications`):** Dashboard UI, 6-month chart, Insights screen, monthly budget UI, local notifications, and demo data.
4. **Member 4 (`feature/ai-and-build`):** Node.js AI proxy, AI Quick Add (text + voice + receipt scan), AI insights wording, PR integration, Android permissions, and final APK build/QA.

---

## Getting Started

### AI proxy

Install Node.js 20.6 or newer. Copy `server/.env.example` to `server/.env` and
set `GEMINI_API_KEY` and `GEMINI_MODEL` to values available in Google AI Studio.
Keep `.env` private. Start the proxy in a separate terminal.

```bash
cd server
npm start
```

See [server/README.md](server/README.md) for configuration and endpoints.

### Flutter

```bash
# 1. Install dependencies
flutter pub get

# 2. Run static analysis
flutter analyze

# 3. Run unit tests
flutter test

# 4. Run on an Android emulator or device
flutter run

# 5. Run with the AI proxy configured
flutter run --dart-define=AI_PROXY_URL=http://10.0.2.2:8787
```

For an Android APK, use `flutter build apk --dart-define=AI_PROXY_URL=http://10.0.2.2:8787`.
The emulator address works only on the local Android emulator. For a physical
device or deployment, use a reachable proxy URL as described in the server guide.
