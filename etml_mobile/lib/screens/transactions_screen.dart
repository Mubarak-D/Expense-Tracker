import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants.dart';
import '../core/theme.dart';
import '../providers/expense_provider.dart';
import '../services/api_service.dart';
import '../widgets/expense_card.dart';
import '../widgets/expense_edit_sheet.dart';
import '../widgets/insight_helpers.dart';

class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key});

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  String? _category;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final transactions = ref.watch(transactionsProvider);
    final rows = <Widget>[
      Text('Transactions', style: Theme.of(context).textTheme.headlineMedium),
      const SizedBox(height: 16),
      _LedgerFilters(
        controller: _searchController,
        query: _query,
        category: _category,
        onQueryChanged: (value) => setState(() => _query = value),
        onCategoryChanged: (value) => setState(() => _category = value),
      ),
      const SizedBox(height: 16),
      ...transactions.when(
        data: _ledgerRows,
        loading: () => const [_LedgerSkeleton()],
        error: (error, _) => [_ErrorLedger(message: '$error')],
      ),
    ];

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => ref.read(transactionsProvider.notifier).refresh(),
          child: ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
            itemCount: rows.length,
            itemBuilder: (context, index) => rows[index],
          ),
        ),
      ),
    );
  }

  /// Total, then expenses newest first under one heading per day.
  List<Widget> _ledgerRows(List<Expense> items) {
    if (items.isEmpty) return const [_EmptyLedger()];
    final visible = _filterExpenses(items).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    if (visible.isEmpty) return const [_NoFilterMatches()];

    final days = <String, List<Expense>>{};
    for (final expense in visible) {
      days.putIfAbsent(dayLabel(expense.date.toLocal()), () => []).add(expense);
    }
    double sum(List<Expense> list) =>
        list.fold<double>(0, (total, item) => total + item.amount);

    return [
      _TotalSummary(total: sum(visible), count: visible.length),
      for (final day in days.entries) ...[
        _DayHeader(label: day.key, total: sum(day.value)),
        for (final expense in day.value)
          ExpenseCard(
            key: ValueKey(expense.id),
            expense: expense,
            showDate: false,
            onTap: () => showExpenseSheet(context, expense),
          ),
      ],
    ];
  }

  List<Expense> _filterExpenses(List<Expense> items) {
    final normalizedQuery = _query.trim().toLowerCase();

    return items
        .where((expense) {
          final matchesCategory =
              _category == null || expense.category == _category;
          final matchesQuery =
              normalizedQuery.isEmpty ||
              expense.description.toLowerCase().contains(normalizedQuery) ||
              expense.category.toLowerCase().contains(normalizedQuery) ||
              expense.predictedCategory.toLowerCase().contains(normalizedQuery);

          return matchesCategory && matchesQuery;
        })
        .toList(growable: false);
  }
}

class _LedgerFilters extends StatelessWidget {
  const _LedgerFilters({
    required this.controller,
    required this.query,
    required this.category,
    required this.onQueryChanged,
    required this.onCategoryChanged,
  });

  final TextEditingController controller;
  final String query;
  final String? category;
  final ValueChanged<String> onQueryChanged;
  final ValueChanged<String?> onCategoryChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: controller,
          onChanged: onQueryChanged,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: 'Search ledger',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: query.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Clear search',
                    onPressed: () {
                      controller.clear();
                      onQueryChanged('');
                    },
                    icon: const Icon(Icons.close_rounded),
                  ),
          ),
        ),
        const SizedBox(height: 10),
        // Flutter web ignores mouse drags on scrollables unless asked.
        ScrollConfiguration(
          behavior: ScrollConfiguration.of(
            context,
          ).copyWith(dragDevices: PointerDeviceKind.values.toSet()),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              spacing: 8,
              children: [
                FilterChip(
                  label: const Text('All'),
                  selected: category == null,
                  onSelected: (_) => onCategoryChanged(null),
                ),
                for (final item in ApiConstants.categories)
                  FilterChip(
                    label: Text(item),
                    selected: category == item,
                    onSelected: (on) => onCategoryChanged(on ? item : null),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _TotalSummary extends StatelessWidget {
  const _TotalSummary({required this.total, required this.count});

  final double total;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: glassDecoration(),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '$count visible ${count == 1 ? 'item' : 'items'}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          Text(
            formatMoney(total),
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              fontFeatures: tabularFigures,
            ),
          ),
        ],
      ),
    );
  }
}

class _DayHeader extends StatelessWidget {
  const _DayHeader({required this.label, required this.total});

  final String label;
  final double total;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelLarge?.copyWith(
      color: EtmlColors.muted,
      fontFeatures: tabularFigures,
    );
    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 22, 4, 10),
        child: Row(
          children: [
            Expanded(child: Text(label, style: style)),
            Text(formatMoney(total), style: style),
          ],
        ),
      ),
    );
  }
}

class _LedgerSkeleton extends StatelessWidget {
  const _LedgerSkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(5, (index) {
        return Container(
          height: 84,
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.055),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: 0.55 + (index % 2) * 0.18,
              child: Container(
                height: 12,
                margin: const EdgeInsets.only(left: 18),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}

class _EmptyLedger extends StatelessWidget {
  const _EmptyLedger();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.055),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.receipt_long_rounded,
            color: EtmlColors.cyan,
            size: 42,
          ),
          const SizedBox(height: 14),
          Text(
            'No expenses yet',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 6),
          Text(
            'Add your first expense and it will appear here with its ML category.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}

class _NoFilterMatches extends StatelessWidget {
  const _NoFilterMatches();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.055),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.filter_alt_off_rounded,
            color: EtmlColors.cyan,
            size: 42,
          ),
          const SizedBox(height: 14),
          Text('No matches', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 6),
          Text(
            'Try another search or category.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}

class _ErrorLedger extends StatelessWidget {
  const _ErrorLedger({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: EtmlColors.danger.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: EtmlColors.danger.withValues(alpha: 0.28)),
      ),
      child: Text(
        message,
        style: Theme.of(
          context,
        ).textTheme.bodyMedium?.copyWith(color: EtmlColors.danger),
      ),
    );
  }
}
