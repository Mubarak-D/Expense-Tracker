import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme.dart';
import '../providers/auth_provider.dart';
import '../providers/stats_provider.dart';
import '../services/api_service.dart';
import '../widgets/budget_goal_card.dart';
import '../widgets/feedback_panel.dart';
import '../widgets/insight_helpers.dart';

class InsightsScreen extends ConsumerWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(expenseStatsProvider);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () async => ref.invalidate(expenseStatsProvider),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Insights',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Sign out',
                    onPressed: () =>
                        ref.read(authControllerProvider.notifier).logout(),
                    icon: const Icon(Icons.logout_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              stats.when(
                data: (value) => value.isEmpty
                    ? const _InsightsEmpty()
                    : _InsightsContent(stats: value),
                loading: () => const _InsightsSkeleton(),
                error: (error, _) => _InsightsError(
                  message: '$error',
                  onRetry: () => ref.invalidate(expenseStatsProvider),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InsightsContent extends StatelessWidget {
  const _InsightsContent({required this.stats});

  final ExpenseStats stats;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _HeroSpendCard(stats: stats),
        const SizedBox(height: 12),
        const BudgetGoalCard(),
        const SizedBox(height: 12),
        _StatGrid(stats: stats),
        const SizedBox(height: 12),
        _TrendCard(days: stats.last30Days),
        const SizedBox(height: 12),
        _CategoryBreakdown(items: stats.categoryBreakdown),
        const SizedBox(height: 12),
        const FeedbackPanel(),
      ],
    );
  }
}

class _HeroSpendCard extends StatelessWidget {
  const _HeroSpendCard({required this.stats});

  final ExpenseStats stats;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final change = stats.monthComparisonPercentage;
    // Spending more is the warning; icon and wording carry it without colour.
    final up = change > 0;
    final color = up ? EtmlColors.onHeroWarning : EtmlColors.lime;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 26),
      decoration: BoxDecoration(
        color: EtmlColors.hero,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Spent this month',
            style: text.labelLarge?.copyWith(color: EtmlColors.onHeroMuted),
          ),
          const SizedBox(height: 8),
          FittedBox(
            child: Text(
              formatMoney(stats.monthlyTotal),
              style: text.displayMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                letterSpacing: -1,
                fontFeatures: tabularFigures,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(
                up ? Icons.trending_up_rounded : Icons.trending_down_rounded,
                color: color,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${change.abs().toStringAsFixed(1)}% '
                  '${up ? 'more' : 'less'} than all of last month '
                  '(${formatMoney(stats.lastMonthTotal)})',
                  style: text.bodyMedium?.copyWith(color: color),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatGrid extends StatelessWidget {
  const _StatGrid({required this.stats});

  final ExpenseStats stats;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 680;
        final width = isWide
            ? (constraints.maxWidth - 12) / 2
            : constraints.maxWidth;

        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            SizedBox(
              width: width,
              child: _MetricCard(
                icon: Icons.category_rounded,
                label: 'Top category',
                value: stats.topCategory?.category ?? 'None',
                detail: stats.topCategory == null
                    ? 'No category spend yet'
                    : formatMoney(stats.topCategory!.total),
              ),
            ),
            SizedBox(
              width: width,
              child: _MetricCard(
                icon: Icons.today_rounded,
                label: 'Daily average',
                value: formatMoney(stats.dailyAverage),
                detail: 'Current month pace',
              ),
            ),
          ],
        );
      },
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.detail,
  });

  final IconData icon;
  final String label;
  final String value;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: glassDecoration(),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: EtmlColors.accent.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(
                color: EtmlColors.accent.withValues(alpha: 0.2),
              ),
            ),
            child: Icon(icon, color: EtmlColors.accent, size: 21),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: Theme.of(
                    context,
                  ).textTheme.labelMedium?.copyWith(color: EtmlColors.muted),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: EtmlColors.text,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  detail,
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: EtmlColors.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

double _peak(List<DailySpend> days) =>
    days.fold<double>(0, (peak, day) => math.max(peak, day.total));

class _TrendCard extends StatelessWidget {
  const _TrendCard({required this.days});

  final List<DailySpend> days;

  @override
  Widget build(BuildContext context) {
    final activeDays = days.where((day) => day.total > 0).length;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: glassDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionHeader(
            icon: Icons.show_chart_rounded,
            title: 'Last 30 days',
            detail: '$activeDays active spending days',
          ),
          const SizedBox(height: 18),
          Semantics(
            label:
                'Daily spending chart. Highest day ${formatMoney(_peak(days))}.',
            child: SizedBox(
              height: 132,
              width: double.infinity,
              child: CustomPaint(
                painter: _SparklinePainter(
                  values: days
                      .map((item) => item.total)
                      .toList(growable: false),
                ),
              ),
            ),
          ),
          if (days.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  dayLabel(days.first.date),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                Text(
                  'Peak ${formatMoney(_peak(days))}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                Text(
                  dayLabel(days.last.date),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _CategoryBreakdown extends StatelessWidget {
  const _CategoryBreakdown({required this.items});

  final List<CategorySpend> items;

  @override
  Widget build(BuildContext context) {
    final visibleItems = items.where((item) => item.total > 0).toList();
    final maxTotal = visibleItems.fold<double>(
      0,
      (max, item) => math.max(max, item.total),
    );

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: glassDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionHeader(
            icon: Icons.bar_chart_rounded,
            title: 'Category breakdown',
            detail: 'This month',
          ),
          const SizedBox(height: 16),
          if (visibleItems.isEmpty)
            Text(
              'No category totals yet.',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: EtmlColors.muted),
            )
          else
            for (var index = 0; index < visibleItems.length; index++)
              _CategoryRow(
                item: visibleItems[index],
                progress: maxTotal == 0
                    ? 0
                    : visibleItems[index].total / maxTotal,
                index: index,
              ),
        ],
      ),
    );
  }
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({
    required this.item,
    required this.progress,
    required this.index,
  });

  final CategorySpend item;
  final double progress;
  final int index;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: progress.clamp(0, 1)),
      duration: Duration(milliseconds: 420 + index * 70),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      item.category,
                      style: Theme.of(
                        context,
                      ).textTheme.labelLarge?.copyWith(color: EtmlColors.text),
                    ),
                  ),
                  Text(
                    formatMoney(item.total),
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: EtmlColors.muted,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  minHeight: 8,
                  value: value,
                  color: EtmlColors.accent,
                  backgroundColor: EtmlColors.fill,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.icon,
    required this.title,
    required this.detail,
  });

  final IconData icon;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: EtmlColors.accent, size: 20),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: EtmlColors.text,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        Text(
          detail,
          style: Theme.of(
            context,
          ).textTheme.labelMedium?.copyWith(color: EtmlColors.muted),
        ),
      ],
    );
  }
}

class _InsightsSkeleton extends StatelessWidget {
  const _InsightsSkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _SkeletonBox(height: 170, width: double.infinity),
        const SizedBox(height: 14),
        Row(
          children: const [
            Expanded(child: _SkeletonBox(height: 94)),
            SizedBox(width: 12),
            Expanded(child: _SkeletonBox(height: 94)),
          ],
        ),
        const SizedBox(height: 18),
        const _SkeletonBox(height: 180, width: double.infinity),
        const SizedBox(height: 18),
        const _SkeletonBox(height: 220, width: double.infinity),
      ],
    );
  }
}

class _SkeletonBox extends StatelessWidget {
  const _SkeletonBox({required this.height, this.width});

  final double height;
  final double? width;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      width: width,
      decoration: BoxDecoration(
        color: EtmlColors.fill,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: EtmlColors.outline),
      ),
    );
  }
}

class _InsightsEmpty extends StatelessWidget {
  const _InsightsEmpty();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: glassDecoration(),
      child: Column(
        children: [
          const Icon(
            Icons.insights_rounded,
            color: EtmlColors.accent,
            size: 44,
          ),
          const SizedBox(height: 14),
          Text(
            'No expenses yet',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            'Add your first expense to unlock spending insights.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}

class _InsightsError extends StatelessWidget {
  const _InsightsError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: EtmlColors.danger.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: EtmlColors.danger.withValues(alpha: 0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Insights unavailable',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: EtmlColors.text,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: EtmlColors.danger),
          ),
          const SizedBox(height: 12),
          TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  const _SparklinePainter({required this.values});

  final List<double> values;

  @override
  void paint(Canvas canvas, Size size) {
    final axisPaint = Paint()
      ..color = EtmlColors.outline
      ..strokeWidth = 1;
    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          EtmlColors.accent.withValues(alpha: 0.18),
          EtmlColors.accent.withValues(alpha: 0.0),
        ],
      ).createShader(Offset.zero & size);
    final linePaint = Paint()
      ..color = EtmlColors.accent
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    for (var i = 0; i < 4; i++) {
      final y = size.height * (i / 3);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), axisPaint);
    }

    if (values.length < 2 || values.every((value) => value == 0)) {
      final y = size.height * 0.68;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), linePaint);
      return;
    }

    final maxValue = values.reduce(math.max);
    final path = Path();
    final fillPath = Path();

    for (var index = 0; index < values.length; index++) {
      final x = size.width * (index / (values.length - 1));
      final normalized = maxValue == 0 ? 0 : values[index] / maxValue;
      final y = size.height - (normalized * size.height * 0.82) - 10;

      if (index == 0) {
        path.moveTo(x, y);
        fillPath.moveTo(x, size.height);
        fillPath.lineTo(x, y);
      } else {
        path.lineTo(x, y);
        fillPath.lineTo(x, y);
      }
    }

    fillPath.lineTo(size.width, size.height);
    fillPath.close();

    canvas.drawPath(fillPath, fillPaint);
    canvas.drawPath(path, linePaint);
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) {
    return oldDelegate.values != values;
  }
}
