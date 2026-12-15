import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_strings.dart';
import '../core/category_style.dart';
import '../models/transaction_record.dart';
import '../models/transaction_type.dart';
import 'app_card.dart';

class TransactionTile extends StatelessWidget {
  const TransactionTile({super.key, required this.record, this.onTap});

  final TransactionRecord record;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    final style = categoryStyle(record.category);
    final income = record.type == TransactionType.income;
    final accent = income
        ? AppColors.incomeColor(context)
        : AppColors.expenseColor(context);
    final title = s.category(record.category);
    final note = record.description.trim();
    final value = '${income ? '+' : '−'}${s.money(record.amountCents)}';
    final amount = Text(
      value,
      textDirection: TextDirection.ltr,
      style: theme.textTheme.titleSmall?.copyWith(
        fontWeight: FontWeight.w700,
        color: theme.brightness == Brightness.dark
            ? accent
            : Color.alphaBlend(theme.colorScheme.onSurface.withAlpha(85), accent),
      ),
    );
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: theme.textTheme.titleMedium),
        if (note.isNotEmpty)
          Text(
            note,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
      ],
    );
    return Semantics(
      container: true,
      excludeSemantics: true,
      button: onTap != null,
      onTap: onTap,
      label: [
        s.transactionType(record.type), title, if (note.isNotEmpty) note,
        s.money(record.amountCents), s.formatDate(record.date),
      ].join(', '),
      child: AppCard(
        onTap: onTap,
        padding: const EdgeInsets.all(14),
        child: LayoutBuilder(builder: (context, bounds) {
          final stack = bounds.maxWidth < 300 || value.length > 15 ||
              MediaQuery.textScalerOf(context).scale(14) > 17;
          return Row(
            children: [
              CircleAvatar(
                backgroundColor: style.color.withAlpha(30),
                child: Icon(style.icon, color: style.color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: stack
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [details, const SizedBox(height: 4), amount],
                      )
                    : details,
              ),
              if (!stack) ...[
                const SizedBox(width: 8),
                Flexible(child: amount),
              ],
            ],
          );
        }),
      ),
    );
  }
}
