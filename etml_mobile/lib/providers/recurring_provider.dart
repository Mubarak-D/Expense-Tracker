import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/api_service.dart';
import 'auth_provider.dart';
import 'expense_provider.dart';

final recurringExpensesProvider =
    AsyncNotifierProvider<RecurringExpensesController, List<RecurringExpense>>(
      RecurringExpensesController.new,
    );

class RecurringExpensesController
    extends AsyncNotifier<List<RecurringExpense>> {
  final _posting = <String>{};

  @override
  Future<List<RecurringExpense>> build() {
    ref.watch(authTokenProvider);
    return ref.read(apiServiceProvider).getRecurringExpenses();
  }

  Future<void> create({
    required double amount,
    required String description,
    required String category,
    required DateTime nextRunDate,
  }) async {
    final recurringExpense = await ref
        .read(apiServiceProvider)
        .createRecurringExpense(
          amount: amount,
          description: description,
          category: category,
          nextRunDate: nextRunDate,
        );
    final current = state.value ?? const <RecurringExpense>[];
    state = AsyncData([recurringExpense, ...current]);
  }

  /// Returns false when a post for this template is already in flight.
  Future<bool> postNow(String id) async {
    if (!_posting.add(id)) return false;
    try {
      final result = await ref
          .read(apiServiceProvider)
          .postRecurringExpense(id);
      final current = state.value ?? const <RecurringExpense>[];
      state = AsyncData([
        for (final item in current)
          if (item.id == id) result.recurringExpense else item,
      ]);
      ref.invalidate(transactionsProvider);
      ref.invalidate(feedbackSummaryProvider);
      return true;
    } finally {
      _posting.remove(id);
    }
  }

  Future<void> delete(String id) async {
    await ref.read(apiServiceProvider).deleteRecurringExpense(id);
    final current = state.value ?? const <RecurringExpense>[];
    state = AsyncData([
      for (final item in current)
        if (item.id != id) item,
    ]);
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(apiServiceProvider).getRecurringExpenses(),
    );
  }
}
