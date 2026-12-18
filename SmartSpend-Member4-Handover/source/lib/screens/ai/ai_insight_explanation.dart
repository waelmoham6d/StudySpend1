import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_strings.dart';
import '../../state/finance_controller.dart';
import 'ai_service.dart';

/// Member 4's AI wording for the locally calculated insights.
class AiInsightExplanation extends StatefulWidget {
  const AiInsightExplanation({super.key});

  @override
  State<AiInsightExplanation> createState() => _AiInsightExplanationState();
}

class _AiInsightExplanationState extends State<AiInsightExplanation> {
  bool _loading = false;
  String? _text;
  String? _error;

  Future<void> _explain() async {
    final strings = AppStrings.of(context);
    final summary = context.read<FinanceController>().insightsSummary();
    setState(() {
      _loading = true;
      _text = null;
      _error = null;
    });
    try {
      final result = await AiService().explain({
        'locale': strings.isArabic ? 'ar' : 'en',
        'month': strings.formatMonthYear(summary.month),
        'current_month_expense_cents': summary.currentMonthExpenseCents,
        'previous_month_expense_cents': summary.previousMonthExpenseCents,
        'change_percent': summary.changePercent,
        'top_category': summary.topCategory == null
            ? null
            : strings.category(summary.topCategory!),
        'top_category_cents': summary.topCategoryCents,
        'transaction_count_this_month': summary.transactionCountThisMonth,
      });
      if (mounted) setState(() => _text = result);
    } catch (_) {
      if (mounted) {
        setState(() => _error = strings.isArabic
            ? 'تعذر الاتصال بخادم الذكاء الاصطناعي. جرّب تاني.'
            : 'Could not reach the AI service. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        OutlinedButton.icon(
          onPressed: _loading ? null : _explain,
          icon: const Icon(Icons.auto_awesome_rounded),
          label: Text(strings.explainWithAi),
        ),
        if (_loading) const CircularProgressIndicator(),
        if (_text != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(_text!),
          ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(_error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ),
      ],
    );
  }
}
