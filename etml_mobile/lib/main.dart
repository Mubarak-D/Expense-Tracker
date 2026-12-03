import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import 'core/theme.dart';
import 'providers/auth_provider.dart';
import 'screens/add_expense_screen.dart';
import 'screens/insights_screen.dart';
import 'screens/login_screen.dart';
import 'screens/recurring_screen.dart';
import 'screens/transactions_screen.dart';
import 'widgets/premium_loader.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Load the font before first layout, or chips keep fallback-font widths.
  try {
    EtmlTheme.light; // requests the font
    await GoogleFonts.pendingFonts().timeout(const Duration(seconds: 3));
  } catch (_) {
    // Offline or slow: start with the fallback font.
  }
  runApp(const ProviderScope(child: EtmlApp()));
}

final _navigatorKey = GlobalKey<NavigatorState>();

class EtmlApp extends ConsumerWidget {
  const EtmlApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);

    // Sheets and dialogs must not stay on top of the login screen.
    ref.listen(authTokenProvider, (previous, next) {
      if (previous != null && next == null) {
        _navigatorKey.currentState?.popUntil((route) => route.isFirst);
      }
    });

    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: 'ETML',
      debugShowCheckedModeBanner: false,
      theme: EtmlTheme.light,
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 520),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        child: auth.when(
          data: (state) => state.isAuthenticated
              ? MainShell(
                  key: const ValueKey('main-shell'),
                  initialIndex: state.landingIndex,
                )
              : const LoginScreen(key: ValueKey('login-screen')),
          loading: () => const _BootScreen(key: ValueKey('boot-screen')),
          error: (_, __) => const LoginScreen(key: ValueKey('login-error')),
        ),
      ),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  late int _index = widget.initialIndex;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          // Keeps a half-typed expense and the ledger filters across tabs.
          child: IndexedStack(
            index: _index,
            children: const [
              InsightsScreen(),
              AddExpenseScreen(),
              TransactionsScreen(),
              RecurringScreen(),
            ],
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (value) => setState(() => _index = value),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.insights_rounded),
            label: 'Insights',
          ),
          NavigationDestination(icon: Icon(Icons.add_rounded), label: 'Add'),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_rounded),
            label: 'Ledger',
          ),
          NavigationDestination(
            icon: Icon(Icons.event_repeat_rounded),
            label: 'Recurring',
          ),
        ],
      ),
    );
  }
}

class _BootScreen extends StatelessWidget {
  const _BootScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: PremiumLoader(size: 46)));
  }
}
