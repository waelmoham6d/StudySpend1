import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/app_strings.dart';
import '../../core/category_style.dart';
import '../../models/spend_category.dart';
import '../../models/transaction_record.dart';
import '../../models/transaction_type.dart';
import '../../state/finance_controller.dart';
import '../../utils/finance_calculator.dart';
import '../../utils/transaction_amount.dart';
import '../../widgets/app_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/info_banner.dart';
import '../../widgets/transaction_tile.dart';
import 'transaction_controls.dart';
import 'transaction_form_screen.dart';

/// Input is the calculator's sorted view. Each run has just one header.
bool startsDay(List<TransactionRecord> rows, int index) =>
    index == 0 || dateOnly(rows[index].date) != dateOnly(rows[index - 1].date);

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  final _query = TextEditingController();
  TransactionType? _type;
  SpendCategory? _category;
  DateTimeRange? _dates;
  bool _opening = false;
  bool _deleting = false;

  bool get _filtered => _type != null || _category != null ||
      _dates != null || _query.text.trim().isNotEmpty;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _reset() {
    FocusScope.of(context).unfocus();
    setState(() {
      _type = null;
      _category = null;
      _dates = null;
      _query.clear();
    });
  }

  Future<void> _open([TransactionRecord? record]) async {
    if (_opening || _deleting) return;
    _opening = true;
    FocusScope.of(context).unfocus();
    try {
      await Navigator.of(context).push<bool>(
        MaterialPageRoute<bool>(
          builder: (_) => TransactionFormScreen(existing: record),
        ),
      );
    } finally {
      _opening = false;
    }
  }

  Future<void> _pickRange() async {
    FocusScope.of(context).unfocus();
    final picked = await showDateRangePicker(
      context: context,
      initialDateRange: _dates,
      firstDate: DateTime(1000),
      lastDate: DateTime(9999, 12, 31),
    );
    if (!mounted || picked == null || picked.end.isBefore(picked.start)) return;
    setState(() {
      _dates = DateTimeRange(start: dateOnly(picked.start), end: dateOnly(picked.end));
    });
  }

  Future<bool> _delete(TransactionRecord record) async {
    final id = record.id;
    final controller = context.read<FinanceController>();
    if (id == null || _deleting || _opening || controller.isWriting ||
        controller.isLoading) return false;
    _deleting = true;
    final s = AppStrings.of(context);
    try {
      if (!await confirmDeletion(context, record) || !mounted) return false;
      await controller.delete(id);
      if (mounted) transactionNotice(context, s.deleted);
    } on CommittedRefreshException {
      if (mounted) transactionNotice(context, s.refreshAfterWrite);
    } catch (_) {
      if (mounted) transactionNotice(context, s.deleteFailed);
    } finally {
      _deleting = false;
    }
    // Provider removes the row after persistence. Dismissible must never
    // independently remove it or attempt to resize a now-disposed child.
    return false;
  }

  Widget _row(TransactionRecord record, bool header, AppStrings s) {
    final theme = Theme.of(context);
    final id = record.id;
    final tile = TransactionTile(
      record: record,
      onTap: id == null ? null : () => _open(record),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (header)
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(2, 12, 2, 8),
            child: Semantics(
              header: true,
              child: Text(
                s.formatDate(record.date),
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        if (id == null)
          tile
        else
          Dismissible(
            key: ValueKey<int>(id),
            direction: DismissDirection.endToStart,
            confirmDismiss: (_) => _delete(record),
            background: Container(
              decoration: BoxDecoration(
                color: theme.colorScheme.errorContainer,
                borderRadius: BorderRadius.circular(20),
              ),
              alignment: AlignmentDirectional.centerEnd,
              padding: const EdgeInsetsDirectional.only(end: 22),
              child: Icon(
                Icons.delete_outline,
                color: theme.colorScheme.onErrorContainer,
                semanticLabel: s.delete,
              ),
            ),
            child: tile,
          ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _filters(AppStrings s) {
    final category = _category;
    final dates = _dates;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TypeChoices(
          includeAll: true,
          value: _type,
          onChanged: (type) {
            FocusScope.of(context).unfocus();
            setState(() {
              _type = type;
              if (type != null && _category?.supports(type) != true) {
                _category = null;
              }
            });
          },
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            InputChip(
              key: const ValueKey('category-filter'),
              avatar: category == null
                  ? const Icon(Icons.grid_view_outlined, size: 18)
                  : Icon(categoryStyle(category).icon,
                      color: categoryStyle(category).color, size: 18),
              label: Text(category == null ? s.allCategories : s.category(category)),
              selected: category != null,
              showCheckmark: false,
              onPressed: () => pickCategory(
                context,
                type: _type,
                selected: category,
                includeAll: true,
                onChanged: (value) => setState(() => _category = value),
              ),
              deleteButtonTooltipMessage: s.clearCategory,
              onDeleted: category == null ? null : () => setState(() => _category = null),
            ),
            InputChip(
              key: const ValueKey('date-filter'),
              avatar: const Icon(Icons.date_range_outlined, size: 18),
              label: Text(s.dateRange),
              showCheckmark: false,
              selected: dates != null,
              onPressed: _pickRange,
              deleteButtonTooltipMessage: s.clearDates,
              onDeleted: dates == null ? null : () => setState(() => _dates = null),
            ),
          ],
        ),
        if (dates != null)
          Text(
            dates.start == dates.end
                ? s.formatDate(dates.start)
                : '${s.formatDate(dates.start)} – ${s.formatDate(dates.end)}',
            style: Theme.of(context).textTheme.labelLarge,
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<FinanceController>();
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    if (!controller.hasLoaded || (controller.isLoading && controller.isEmpty)) {
      return Center(child: CircularProgressIndicator(semanticsLabel: s.loading));
    }
    if (controller.error != null) {
      return ListView(
        padding: const EdgeInsets.all(20),
        children: [
          EmptyState(
            icon: Icons.error_outline,
            title: s.errorTitle,
            message: s.errorBody,
            actionLabel: s.retry,
            onAction: controller.refresh,
          ),
        ],
      );
    }
    final rows = FinanceCalculator.filter(
      controller.transactions,
      query: _query.text.trim(),
      type: _type,
      category: _category,
      from: _dates?.start,
      to: _dates?.end,
    );
    final empty = controller.isEmpty;
    final searching = _query.text.trim().isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (controller.isLoading || controller.isWriting)
          LinearProgressIndicator(semanticsLabel: s.loading),
        Expanded(
          child: RefreshIndicator(
            onRefresh: controller.refresh,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                SliverPadding(
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 0),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          key: const ValueKey('search'),
                          controller: _query,
                          onChanged: (_) => setState(() {}),
                          onTapOutside: (_) => FocusScope.of(context).unfocus(),
                          textInputAction: TextInputAction.search,
                          decoration: InputDecoration(
                            hintText: s.searchHint,
                            prefixIcon: const Icon(Icons.search_rounded),
                            suffixIcon: _query.text.isEmpty
                                ? null
                                : IconButton(
                                    tooltip: s.clearSearch,
                                    onPressed: () => setState(_query.clear),
                                    icon: const Icon(Icons.close),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        _Totals(rows: rows),
                        const SizedBox(height: 12),
                        _filters(s),
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Semantics(
                              liveRegion: true,
                              child: Text(s.results(rows.length), style: theme.textTheme.titleMedium),
                            ),
                            if (_filtered || _query.text.isNotEmpty)
                              TextButton(
                                key: const ValueKey('reset'),
                                onPressed: _reset,
                                child: Text(s.clearFilters),
                              ),
                          ],
                        ),
                        if (empty)
                          EmptyState(
                            icon: Icons.account_balance_wallet_outlined,
                            title: s.noTransactions,
                            message: s.startTracking,
                            actionLabel: s.newTransaction,
                            onAction: () => _open(),
                          )
                        else if (rows.isEmpty)
                          EmptyState(
                            icon: Icons.search_off,
                            title: s.noResults,
                            message: searching ? s.changeSearch : s.changeFilters,
                            actionLabel: s.clearFilters,
                            onAction: _reset,
                          ),
                      ],
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  sliver: SliverList.builder(
                    itemCount: rows.length,
                    itemBuilder: (_, index) => _row(rows[index], startsDay(rows, index), s),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (!empty && MediaQuery.viewInsetsOf(context).bottom == 0)
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 12),
            child: FilledButton.icon(
              onPressed: controller.isWriting ? null : () => _open(),
              icon: const Icon(Icons.add),
              label: Text(s.newTransaction),
            ),
          ),
      ],
    );
  }
}

class _Totals extends StatelessWidget {
  const _Totals({required this.rows});
  final List<TransactionRecord> rows;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    if (!TransactionType.values.every((type) => fitsTotal(rows, type))) {
      return InfoBanner(message: s.totalLimit, kind: BannerKind.warning);
    }
    final income = FinanceCalculator.totalForType(rows, TransactionType.income);
    final expense = FinanceCalculator.totalForType(rows, TransactionType.expense);
    final theme = Theme.of(context);
    Widget metric(String label, int cents, IconData icon, Color color) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Icon(icon, size: 18, color: color),
              Text(label, style: theme.textTheme.labelLarge),
            ],
          ),
          const SizedBox(height: 4),
          Text(s.money(cents), style: theme.textTheme.titleMedium,
              textDirection: TextDirection.ltr),
        ],
      );
    }

    final incoming = metric(s.income, income, Icons.south_west_rounded,
        AppColors.incomeColor(context));
    final outgoing = metric(s.expense, expense, Icons.north_east_rounded,
        AppColors.expenseColor(context));
    return AppCard(
      child: LayoutBuilder(builder: (context, bounds) {
        final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
        final large = income >= 100000000 || expense >= 100000000;
        if (bounds.maxWidth < 290 * scale || large) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [incoming, const Divider(height: 22), outgoing],
          );
        }
        return Row(
          children: [
            Expanded(child: incoming),
            Container(width: 1, height: 38, color: theme.dividerColor),
            const SizedBox(width: 14),
            Expanded(child: outgoing),
          ],
        );
      }),
    );
  }
}
