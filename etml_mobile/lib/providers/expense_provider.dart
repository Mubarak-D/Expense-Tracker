import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/api_service.dart';
import 'auth_provider.dart';

final transactionsProvider =
    AsyncNotifierProvider<TransactionsController, List<Expense>>(
      TransactionsController.new,
    );

final feedbackSummaryProvider = FutureProvider<FeedbackSummary>((ref) {
  ref.watch(authTokenProvider);
  return ref.read(apiServiceProvider).getFeedbackSummary();
});

class TransactionsController extends AsyncNotifier<List<Expense>> {
  @override
  Future<List<Expense>> build() {
    ref.watch(authTokenProvider);
    return ref.read(apiServiceProvider).getExpenses();
  }

  Future<Expense> addExpense({
    required double amount,
    required String description,
    String? category,
  }) async {
    final expense = await ref
        .read(apiServiceProvider)
        .createExpense(
          amount: amount,
          description: description,
          category: category,
        );
    final current = state.value;
    if (current == null) {
      ref.invalidateSelf();
    } else {
      state = AsyncData([expense, ...current]);
    }
    ref.invalidate(feedbackSummaryProvider);
    return expense;
  }

  Future<void> updateExpense(
    String id, {
    double? amount,
    String? description,
    String? category,
  }) async {
    final updated = await ref
        .read(apiServiceProvider)
        .updateExpense(
          id: id,
          amount: amount,
          description: description,
          category: category,
        );
    _swap(id, updated);
  }

  Future<void> deleteExpense(String id) async {
    await ref.read(apiServiceProvider).deleteExpense(id);
    _swap(id, null);
  }

  /// Replaces (or with null removes) one expense. Stats and budget watch this
  /// provider, so they refresh on their own.
  void _swap(String id, Expense? next) {
    final current = state.value;
    if (current == null) {
      ref.invalidateSelf();
    } else {
      state = AsyncData([
        for (final expense in current)
          if (expense.id != id) expense else if (next != null) next,
      ]);
    }
    ref.invalidate(feedbackSummaryProvider);
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(apiServiceProvider).getExpenses(),
    );
    ref.invalidate(feedbackSummaryProvider);
  }
}
