import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants.dart';
import '../core/theme.dart';
import '../providers/expense_provider.dart';
import '../services/api_service.dart';
import 'category_badge.dart';
import 'insight_helpers.dart';

Future<void> showExpenseSheet(BuildContext context, Expense expense) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: EtmlColors.surface,
    builder: (context) => _ExpenseSheet(expense),
  );
}

class _ExpenseSheet extends ConsumerStatefulWidget {
  const _ExpenseSheet(this.expense);

  final Expense expense;

  @override
  ConsumerState<_ExpenseSheet> createState() => _ExpenseSheetState();
}

class _ExpenseSheetState extends ConsumerState<_ExpenseSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _initialAmount = widget.expense.amount.toStringAsFixed(2);
  late final _amount = TextEditingController(text: _initialAmount);
  late final _description = TextEditingController(
    text: widget.expense.description,
  );
  late String _category = widget.expense.category;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    _description.dispose();
    super.dispose();
  }

  bool get _descriptionChanged =>
      _description.text.trim() != widget.expense.description;

  Future<void> _save() async {
    if (_busy || !(_formKey.currentState?.validate() ?? false)) return;
    final amount = _amount.text == _initialAmount
        ? null
        : parseAmount(_amount.text);
    final description = _descriptionChanged ? _description.text : null;
    // New text without a category lets the model re-predict. A category the
    // user chose (now or earlier) is sent so it is not overwritten.
    final category =
        _category != widget.expense.category ||
            (_descriptionChanged && widget.expense.corrected)
        ? _category
        : null;
    if (amount == null && description == null && category == null) {
      Navigator.pop(context);
      return;
    }
    await _run(
      () => ref
          .read(transactionsProvider.notifier)
          .updateExpense(
            widget.expense.id,
            amount: amount,
            description: description,
            category: category,
          ),
      'Expense updated.',
    );
  }

  Future<void> _delete() async {
    final confirmed = await confirmAction(
      context,
      title: 'Delete expense?',
      message: '"${widget.expense.description}" will be permanently deleted.',
      action: 'Delete',
    );
    if (!confirmed || !mounted || _busy) return;
    await _run(
      () => ref
          .read(transactionsProvider.notifier)
          .deleteExpense(widget.expense.id),
      'Expense deleted.',
    );
  }

  Future<void> _run(Future<void> Function() action, String done) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
      if (!mounted) return;
      Navigator.pop(context);
      messenger.showSnackBar(SnackBar(content: Text(done)));
    } on ApiException catch (error) {
      // Shown inside the sheet: a snack bar would be hidden behind it.
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        18,
        20,
        22 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Edit expense',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  tooltip: 'Close',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _amount,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Amount',
                prefixIcon: Icon(Icons.attach_money_rounded),
              ),
              validator: (value) =>
                  value == _initialAmount ? null : validateAmount(value),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _description,
              decoration: const InputDecoration(
                labelText: 'Description',
                prefixIcon: Icon(Icons.notes_rounded),
              ),
              validator: (value) =>
                  _descriptionChanged ? validateDescription(value) : null,
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final category in ApiConstants.categories)
                  CategoryBadge(
                    category: category,
                    compact: true,
                    selected: category == _category,
                    onTap: () => setState(() => _category = category),
                  ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: const TextStyle(color: EtmlColors.danger)),
            ],
            const SizedBox(height: 18),
            Row(
              children: [
                TextButton.icon(
                  onPressed: _busy ? null : _delete,
                  icon: const Icon(Icons.delete_outline_rounded),
                  label: const Text('Delete'),
                  style: TextButton.styleFrom(
                    foregroundColor: EtmlColors.danger,
                  ),
                ),
                const Spacer(),
                FilledButton(
                  onPressed: _busy ? null : _save,
                  child: Text(_busy ? 'Saving…' : 'Save changes'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
