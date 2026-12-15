# Android acceptance checklist

## Latest attempt · 15 December 2026

No Android target could be queried. Both adb and emulator commands were unavailable, and the build could not start. All device steps remain open. [Desktop SQL results](evidence/sqlite.txt) are separate from these acceptance checks.

**MANUAL VERIFICATION REQUIRED. All boxes are NOT RUN on Android.** Use a clean test installation only. Keep device, OS, build hash and observed results with the evidence. Use [the build steps](MEMBER2_HANDOVER.md). Never reset or uninstall a personal installation.

## Core workflow

- [ ] Open the second tab. During first load expect a progress indicator, then the empty database prompt and New transaction. Pull down to refresh.
- [ ] Add Income / Salary / 5000 / Monthly salary on 1 October 2026. Add Expense / Food / 200 / Lunch with friends and Expense / Transport / 100 / Transportation on 5 October 2026.
- [ ] Expect three results, 5,000.00 EGP income and 300.00 EGP expenses. One heading per day. October 5 comes first, latest entry first.
- [ ] Choose Income, then Expense. Expect one result, then two. Food gives one expense of 200. Switch to Income. Food must clear.
- [ ] Search `Lunch` and `  lUnCh ` and then `food` with compatible filters. Expect the same record. Combine with an absent term and verify no matches and zero totals. Clear search independently.
- [ ] Filter October 1 through 5 inclusive, then October 5 alone. Expect three and two rows respectively. Cancel a changed selection. Expect the original range. Clear date and category independently. Clear all and verify the initial totals.
- [ ] Edit lunch to 250. Expect 350 expenses and three rows. Inspect test DB or controller to verify the same id and created_at. Move its date and verify regrouping, then restore October 5.
- [ ] Swipe Transport toward the start of the reading direction. Cancel, verify unchanged, repeat and confirm. Expect two rows and 250 expenses. Force-stop and reopen offline. Verify both records and original IDs, no duplicates and no Transport. Verify shared balance of 4,750.
- [ ] In edit mode, cancel delete and verify the current record. On a disposable test record confirm deletion from the form. Restart and verify absence.

## Safety, appearance and integration

- [ ] Test whole amounts, 0.01, ١٥٠٫٥٠, ۰۱۲,۳ and blank or mixed-language multiline descriptions. Expect exact cents, internal line breaks and trimmed outer spaces.
- [ ] Reject blank, zero, negatives, letters, multiple separators, 1.234, out-of-range amounts and incompatible categories. Check single-day historical dates and date cancellation.
- [ ] Open a prefill example from the AI guide. Inspect data before Save. No automatic write. Try an incompatible category, correct it, then save once.
- [ ] Change a form, press Back and cancel, then discard. No warning when unchanged. Tap Save rapidly and press Back during a delayed write. Expect one write.
- [ ] With a controlled test store, force initial read failure, retry, fail insert/update/delete and verify recovery. Fail both post-write reads and verify only refresh is offered. Avoid injecting failures on genuine data.
- [ ] Check Arabic RTL and English LTR in light and dark themes. Inspect a narrow phone, large text, large values, long notes, keyboard scrolling and screen reader announcements. Check swipe direction in each locale.
- [ ] Capture genuine screenshots under `docs/member2/screenshots/` for empty, populated, search, active filters, create, edit, delete confirmation, Arabic light, Arabic dark, English light, English dark, validation and prefilled review. No screenshots exist yet.
