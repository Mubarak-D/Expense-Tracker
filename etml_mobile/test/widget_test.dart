import 'package:etml_mobile/core/theme.dart';
import 'package:etml_mobile/providers/auth_provider.dart';
import 'package:etml_mobile/providers/expense_provider.dart';
import 'package:etml_mobile/providers/goal_provider.dart';
import 'package:etml_mobile/providers/recurring_provider.dart';
import 'package:etml_mobile/providers/stats_provider.dart';
import 'package:etml_mobile/screens/insights_screen.dart';
import 'package:etml_mobile/screens/login_screen.dart';
import 'package:etml_mobile/screens/transactions_screen.dart';
import 'package:etml_mobile/services/api_service.dart';
import 'package:etml_mobile/widgets/budget_goal_card.dart';
import 'package:etml_mobile/widgets/expense_card.dart';
import 'package:etml_mobile/widgets/recurring_expenses_panel.dart';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:etml_mobile/screens/add_expense_screen.dart';
import 'package:etml_mobile/widgets/expense_edit_sheet.dart';
import 'package:etml_mobile/widgets/insight_helpers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _LoggedOutAuthController extends AuthController {
  @override
  Future<AuthState> build() async => const AuthState();
}

void main() {
  testWidgets('ETML app shows login screen', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(_LoggedOutAuthController.new),
        ],
        child: MaterialApp(theme: EtmlTheme.light, home: const LoginScreen()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 800));

    expect(find.text('ETML'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
  });

  testWidgets('corrected expenses show a subtle ledger indicator', (
    tester,
  ) async {
    final expense = Expense(
      id: 'expense-1',
      amount: 42,
      description: 'Ambiguous app purchase',
      category: 'Food',
      predictedCategory: 'Other',
      predictionConfidence: 0.42,
      corrected: true,
      date: DateTime.utc(2026, 5, 2),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: EtmlTheme.light,
        home: Scaffold(body: ExpenseCard(expense: expense)),
      ),
    );

    expect(find.text('Corrected'), findsOneWidget);
    expect(find.text('Food (42%)'), findsOneWidget);
    expect(find.text('2026-05-02'), findsOneWidget);
  });

  testWidgets('a hand-picked category shows no percentage', (tester) async {
    final expense = Expense(
      id: 'expense-3',
      amount: 7.25,
      description: 'Corner bakery',
      category: 'Food',
      predictedCategory: 'Other',
      predictionConfidence: 0,
      corrected: false,
      date: DateTime.utc(2026, 5, 2),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: EtmlTheme.light,
        home: Scaffold(body: ExpenseCard(expense: expense)),
      ),
    );

    expect(find.text('Food'), findsOneWidget);
  });

  test('amounts accept a decimal comma and never misread thousands', () {
    expect(parseAmount('12,50'), 12.5);
    expect(parseAmount(' 7 '), 7);
    for (final bad in ['1,000', '0', '-3', '1.234', 'abc', '', null]) {
      expect(parseAmount(bad), isNull, reason: '$bad');
    }
    expect(validateDescription('x' * 201), isNotNull);
  });

  test('switching account drops the previous user\'s expenses', () async {
    final api = _FakeApi('alice');
    final container = ProviderContainer(
      overrides: [apiServiceProvider.overrideWithValue(api)],
    );
    addTearDown(container.dispose);
    await container.read(authControllerProvider.future);
    container.listen(transactionsProvider, (_, _) {});

    var items = await container.read(transactionsProvider.future);
    expect(items.single.description, 'alice lunch');

    await container.read(authControllerProvider.notifier).logout();
    await container
        .read(authControllerProvider.notifier)
        .login('bob@x.io', 'pw');
    items = await container.read(transactionsProvider.future);
    expect(items.single.description, 'bob lunch');
  });

  test('a 401 signs out, except on the auth endpoints', () async {
    final api = _RejectingApi();
    var signedOut = 0;
    api.onUnauthorized = () => signedOut++;

    await expectLater(
      api.login(email: 'a@b.io', password: 'nope'),
      throwsA(isA<ApiException>()),
    );
    expect(api.token, 'stale');
    expect(signedOut, 0);

    await expectLater(api.getExpenses(), throwsA(isA<ApiException>()));
    expect(api.token, isNull);
    expect(signedOut, 1);
  });

  testWidgets('category can be picked when prediction is unavailable', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final api = _FakeApi('alice');

    await tester.pumpWidget(
      ProviderScope(
        overrides: [apiServiceProvider.overrideWithValue(api)],
        child: MaterialApp(
          theme: EtmlTheme.light,
          home: const AddExpenseScreen(),
        ),
      ),
    );
    await tester.enterText(find.byType(TextFormField).at(0), '9,75');
    await tester.enterText(find.byType(TextFormField).at(1), 'Mystery thing');
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Prediction is unavailable right now.'), findsOneWidget);

    await tester.tap(find.text('Choose category'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Health'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Save expense'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(api.created, [(9.75, 'Health')]);
  });

  for (final (confidence, badge) in [
    (0.9, 'Food (90%)'),
    (0.45, 'Food (45%)'),
  ]) {
    testWidgets('prediction at $confidence is shown on the add screen', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(900, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final api = _FakeApi('alice')..confidence = confidence;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [apiServiceProvider.overrideWithValue(api)],
          child: MaterialApp(
            theme: EtmlTheme.light,
            home: const AddExpenseScreen(),
          ),
        ),
      );
      await tester.enterText(find.byType(TextFormField).at(0), '5');
      await tester.enterText(find.byType(TextFormField).at(1), 'Lunch');
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text(badge), findsOneWidget);

      if (confidence < 0.6) {
        expect(find.text('Low confidence - please confirm'), findsOneWidget);
        await tester.tap(find.text('Confirm'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.text('Category confirmed'), findsOneWidget);
      } else {
        expect(find.text('Suggested for you'), findsOneWidget);
        expect(find.text('Confirm'), findsNothing);
      }

      await tester.tap(find.text('Save expense'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(api.created, [(5.0, 'Food')]);
    });
  }

  testWidgets('tapping delete asks for confirmation before deleting', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final api = _FakeApi('alice');

    await tester.pumpWidget(
      ProviderScope(
        overrides: [apiServiceProvider.overrideWithValue(api)],
        child: MaterialApp(
          theme: EtmlTheme.light,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showExpenseSheet(context, api.lunch),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(api.deleted, isEmpty);

    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(api.deleted, ['alice']);
  });

  testWidgets('insights screen shows an empty state without expenses', (
    tester,
  ) async {
    const emptyStats = ExpenseStats(
      monthlyTotal: 0,
      categoryBreakdown: [],
      topCategory: null,
      dailyAverage: 0,
      last30Days: [],
      thisMonthTotal: 0,
      lastMonthTotal: 0,
      monthComparisonPercentage: 0,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          expenseStatsProvider.overrideWith((ref) async => emptyStats),
        ],
        child: MaterialApp(
          theme: EtmlTheme.light,
          home: const InsightsScreen(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Insights'), findsOneWidget);
    expect(find.text('No expenses yet'), findsOneWidget);
    expect(
      find.text('Add your first expense to unlock spending insights.'),
      findsOneWidget,
    );
  });

  testWidgets('budget goal card shows empty state when no goal is set', (
    tester,
  ) async {
    const goal = BudgetGoalProgress(
      goalSet: false,
      month: '2026-04',
      message: 'No budget goal set for this month.',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          budgetGoalProvider.overrideWith(() => _BudgetGoalStub(goal)),
        ],
        child: MaterialApp(
          theme: EtmlTheme.light,
          home: const Scaffold(body: BudgetGoalCard()),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Budget Goal'), findsOneWidget);
    expect(find.text('Set Goal'), findsOneWidget);
    expect(
      find.text('Set a monthly goal to track your spending progress.'),
      findsOneWidget,
    );
  });

  testWidgets('budget goal card shows over-budget achievement state', (
    tester,
  ) async {
    const goal = BudgetGoalProgress(
      goalSet: true,
      month: '2026-04',
      monthlyLimit: 1000,
      totalSpent: 1200,
      remaining: -200,
      progressPercentage: 120,
      status: 'over_budget',
      achievement: BudgetAchievement(
        title: 'Reset Plan',
        description:
            'You have gone over your goal. Adjust spending or update your monthly target.',
        unlocked: true,
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          budgetGoalProvider.overrideWith(() => _BudgetGoalStub(goal)),
        ],
        child: MaterialApp(
          theme: EtmlTheme.light,
          home: const Scaffold(body: BudgetGoalCard()),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 800));

    expect(find.text('Over Budget'), findsOneWidget);
    expect(find.text('Reset Plan'), findsOneWidget);
    expect(find.text('-\$200'), findsOneWidget);
  });

  testWidgets('recurring panel shows saved templates', (tester) async {
    final recurring = [
      RecurringExpense(
        id: 'recurring-1',
        amount: 2500,
        description: 'Monthly rent',
        category: 'Bills',
        frequency: 'monthly',
        nextRunDate: DateTime.utc(2026, 5, 10),
        active: true,
      ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          recurringExpensesProvider.overrideWith(
            () => _RecurringExpenseStub(recurring),
          ),
        ],
        child: MaterialApp(
          theme: EtmlTheme.light,
          home: const Scaffold(body: RecurringExpensesPanel()),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Recurring'), findsOneWidget);
    expect(find.text('Monthly rent'), findsOneWidget);
    expect(find.text('\$2,500'), findsOneWidget);
    expect(find.text('Next 2026-05-10'), findsOneWidget);
  });

  testWidgets('transactions screen filters ledger by search text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final expenses = [
      Expense(
        id: 'expense-1',
        amount: 12,
        description: 'Coffee shop',
        category: 'Food',
        predictedCategory: 'Food',
        predictionConfidence: 0.92,
        corrected: false,
        date: DateTime.utc(2026, 5, 2),
      ),
      Expense(
        id: 'expense-2',
        amount: 80,
        description: 'Train pass',
        category: 'Transport',
        predictedCategory: 'Transport',
        predictionConfidence: 0.88,
        corrected: false,
        date: DateTime.utc(2026, 5, 3),
      ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          transactionsProvider.overrideWith(() => _TransactionsStub(expenses)),
          recurringExpensesProvider.overrideWith(
            () => _RecurringExpenseStub(const []),
          ),
          feedbackSummaryProvider.overrideWith(
            (ref) async => const FeedbackSummary(
              totalCorrections: 0,
              lowConfidenceCorrections: 0,
              mostCorrectedPredictedCategory: null,
              correctionRate: 0,
            ),
          ),
        ],
        child: MaterialApp(
          theme: EtmlTheme.light,
          home: const TransactionsScreen(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Coffee shop'), findsOneWidget);
    expect(find.text('Train pass'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'coffee');
    await tester.pump();

    expect(find.text('Coffee shop'), findsOneWidget);
    expect(find.text('Train pass'), findsNothing);
    expect(find.text('1 visible item'), findsOneWidget);
  });

  test('money keeps cents only when there are any', () {
    expect(formatMoney(43780), r'$43,780');
    expect(formatMoney(93652.5), r'$93,652.50');
    expect(formatMoney(-200), r'-$200');
    expect(formatMoney(-0.001), r'$0');
  });

  test('ledger day headings', () {
    final now = DateTime(2026, 12, 3, 1);
    expect(dayLabel(DateTime(2026, 12, 3, 23), now: now), 'Today');
    expect(dayLabel(DateTime(2026, 12, 2), now: now), 'Yesterday');
    expect(dayLabel(DateTime(2026, 11, 30), now: now), 'Mon 30 Nov');
    expect(dayLabel(DateTime(2025, 11, 30), now: now), 'Sun 30 Nov 2025');
  });

  for (final (name, screen) in <(String, Widget)>[
    ('login', const LoginScreen()),
    ('add', const AddExpenseScreen()),
  ]) {
    testWidgets('$name screen meets contrast guidelines', (tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final semantics = tester.ensureSemantics();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [apiServiceProvider.overrideWithValue(_FakeApi('alice'))],
          child: MaterialApp(theme: EtmlTheme.light, home: screen),
        ),
      );
      await tester.pumpAndSettle();

      await expectLater(tester, meetsGuideline(textContrastGuideline));
      semantics.dispose();
    });
  }

  testWidgets('ledger meets contrast and tap-target guidelines', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final semantics = tester.ensureSemantics();
    final api = _FakeApi('alice');

    await tester.pumpWidget(
      ProviderScope(
        overrides: [apiServiceProvider.overrideWithValue(api)],
        child: MaterialApp(
          theme: EtmlTheme.light,
          home: const TransactionsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('alice lunch'), findsOneWidget);
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    semantics.dispose();
  });
}

class _BudgetGoalStub extends BudgetGoalController {
  _BudgetGoalStub(this.goal);

  final BudgetGoalProgress goal;

  @override
  Future<BudgetGoalProgress> build() async => goal;
}

class _RecurringExpenseStub extends RecurringExpensesController {
  _RecurringExpenseStub(this.items);

  final List<RecurringExpense> items;

  @override
  Future<List<RecurringExpense>> build() async => items;
}

class _TransactionsStub extends TransactionsController {
  _TransactionsStub(this.items);

  final List<Expense> items;

  @override
  Future<List<Expense>> build() async => items;
}

class _FakeApi extends ApiService {
  _FakeApi(this.token);

  String? token;
  double? confidence; // null: prediction service down
  final created = <(double, String?)>[];
  final deleted = <String>[];

  Expense get lunch => Expense(
    id: token ?? '',
    amount: 10,
    description: '$token lunch',
    category: 'Food',
    predictedCategory: 'Food',
    predictionConfidence: 0.9,
    corrected: false,
    date: DateTime.utc(2026, 5, 2),
  );

  @override
  Future<String?> readToken() async => token;

  @override
  Future<void> clearToken() async => token = null;

  @override
  Future<AuthResult> login({
    required String email,
    required String password,
  }) async {
    token = email.split('@').first;
    return AuthResult(
      user: AppUser(id: token!, name: token!, email: email),
      token: token!,
    );
  }

  @override
  Future<List<Expense>> getExpenses() async => [lunch];

  @override
  Future<PredictionResult> predictCategory(String description) async =>
      PredictionResult.fromJson(
        confidence == null
            ? {'category': 'Other', 'available': false}
            : {'category': 'Food', 'confidence': confidence, 'available': true},
      );

  @override
  Future<Expense> createExpense({
    required double amount,
    required String description,
    String? category,
  }) async {
    created.add((amount, category));
    return lunch;
  }

  @override
  Future<void> deleteExpense(String id) async => deleted.add(id);
}

class _RejectingApi extends ApiService {
  _RejectingApi() : super(adapter: _Always401());

  String? token = 'stale';

  @override
  Future<String?> readToken() async => token;

  @override
  Future<void> clearToken() async => token = null;
}

class _Always401 implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async => ResponseBody.fromString(
    '{"message":"nope"}',
    401,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );

  @override
  void close({bool force = false}) {}
}
