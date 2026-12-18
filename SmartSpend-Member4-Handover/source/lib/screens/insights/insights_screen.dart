import 'package:flutter/material.dart';

import '../../core/app_strings.dart';
import '../ai/ai_insight_explanation.dart';

/// Placeholder screen — to be implemented by Member 3
/// (Branch: feature/dashboard-insights-notifications).
class InsightsScreen extends StatelessWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.insights_rounded,
                  size: 48,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(height: 16),
                Text(
                  strings.memberPlaceholderTitle(3),
                  style: Theme.of(context).textTheme.titleLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  strings.isArabic
                      ? 'مسؤولية العضو 3: مقارنة الشهور، أكبر تصنيف، توزيع المصروفات، وإعدادات الإشعارات المحلية.'
                      : 'Member 3 scope: month-over-month comparison, top category, category breakdown, and local notification settings.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                const AiInsightExplanation(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
