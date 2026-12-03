import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../services/api_service.dart';
import 'category_badge.dart';
import 'insight_helpers.dart';

class ExpenseCard extends StatelessWidget {
  const ExpenseCard({
    super.key,
    required this.expense,
    this.onTap,
    this.showDate = true,
  });

  final Expense expense;
  final VoidCallback? onTap;
  final bool showDate;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    // A percentage is only worth reading when the model was unsure.
    // Zero means no prediction ran (category picked by hand).
    final unsure =
        expense.predictionConfidence > 0 && expense.predictionConfidence < 0.60;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: EtmlColors.surface,
        elevation: 1,
        shadowColor: const Color(0x3310291F),
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                ExcludeSemantics(
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: CategoryBadge.colorFor(expense.category),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(
                      CategoryBadge.iconFor(expense.category),
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        expense.description,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          CategoryBadge(
                            category: expense.category,
                            confidence: unsure
                                ? expense.predictionConfidence
                                : null,
                            compact: true,
                            showIcon: false, // the tile already shows it
                          ),
                          if (expense.corrected) const _CorrectedChip(),
                          if (showDate)
                            Text(
                              formatDate(expense.date.toLocal()),
                              style: text.bodySmall?.copyWith(
                                color: EtmlColors.muted,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  formatMoney(expense.amount),
                  style: text.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    fontFeatures: tabularFigures,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CorrectedChip extends StatelessWidget {
  const _CorrectedChip();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: EtmlColors.accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: EtmlColors.accent.withValues(alpha: 0.22)),
      ),
      child: Text(
        'Corrected',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: EtmlColors.accent,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
