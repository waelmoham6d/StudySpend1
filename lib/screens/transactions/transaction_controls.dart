import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import '../../core/app_strings.dart';
import '../../core/category_style.dart';
import '../../models/spend_category.dart';
import '../../models/transaction_record.dart';
import '../../models/transaction_type.dart';

class TypeChoices extends StatelessWidget {
  const TypeChoices({
    super.key,
    required this.value,
    required this.onChanged,
    this.includeAll = false,
  });

  final TransactionType? value;
  final ValueChanged<TransactionType?> onChanged;
  final bool includeAll;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final scheme = Theme.of(context).colorScheme;
    Widget choice(TransactionType? type, Color color, IconData icon) {
      final selected = type == value;
      return ChoiceChip(
        key: ValueKey('type-${type?.id ?? 'all'}'),
        showCheckmark: false,
        avatar: Icon(selected ? Icons.check_rounded : icon, color: color, size: 18),
        label: Text(type == null ? s.all : s.transactionType(type)),
        selected: selected,
        selectedColor: color.withAlpha(32),
        side: BorderSide(color: selected ? color : scheme.outlineVariant),
        onSelected: (_) => onChanged(type),
      );
    }

    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        if (includeAll) choice(null, scheme.primary, Icons.tune),
        choice(TransactionType.income, AppColors.incomeColor(context),
            Icons.south_west_rounded),
        choice(TransactionType.expense, AppColors.expenseColor(context),
            Icons.north_east_rounded),
      ],
    );
  }
}

Future<void> pickCategory(
  BuildContext context, {
  required TransactionType? type,
  required SpendCategory? selected,
  required ValueChanged<SpendCategory?> onChanged,
  bool includeAll = false,
}) async {
  FocusScope.of(context).unfocus();
  final categories = type == null ? SpendCategory.values : SpendCategory.forType(type);
  // Null means dismiss. The record (value: null) means explicitly clear.
  final result = await showModalBottomSheet<({SpendCategory? value})>(
    context: context,
    useSafeArea: true,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) {
      final s = AppStrings.of(context);
      return SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .72),
          child: ListView(
            shrinkWrap: true,
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 20, 10),
                child: Text(s.categoryLabel, style: Theme.of(context).textTheme.titleLarge),
              ),
              for (final item in <SpendCategory?>[if (includeAll) null, ...categories])
                ListTile(
                  key: ValueKey('option-${item?.id ?? 'all'}'),
                  leading: item == null
                      ? const Icon(Icons.apps_rounded)
                      : Icon(categoryStyle(item).icon, color: categoryStyle(item).color),
                  title: Text(item == null ? s.allCategories : s.category(item)),
                  selected: item == selected,
                  trailing: item == selected ? const Icon(Icons.check_rounded) : null,
                  onTap: () => Navigator.pop<({SpendCategory? value})>(
                    context, (value: item),
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
  if (context.mounted && result != null) onChanged(result.value);
}

Future<bool> confirmDeletion(BuildContext context, TransactionRecord record) async {
  final s = AppStrings.of(context);
  return await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          scrollable: true,
          title: Text(s.confirmDelete),
          content: Text([
            s.category(record.category),
            s.money(record.amountCents),
            s.formatDate(record.date),
            if (record.description.trim().isNotEmpty) record.description,
            s.irreversible,
          ].join('\n')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: Text(s.cancel)),
            TextButton(
              key: const ValueKey('confirm-delete'),
              onPressed: () => Navigator.pop(context, true),
              child: Text(s.delete, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ),
          ],
        ),
      ) ??
      false;
}

void transactionNotice(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
