import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fluxer_app/core/router/fluxer_router.dart';
import 'package:fluxer_app/features/auth/presentation/login_screen.dart';
import 'package:fluxer_app/features/auth/providers/login_view_model.dart';
import 'package:fluxer_app/main.dart' as app;
import 'package:integration_test/integration_test.dart';

/// Walks through the signed-out screens so CI can photograph the simulator.
/// It never submits a form.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('signed-out screens', (WidgetTester tester) async {
    await app.main(<String>[]);
    await _hold(tester, 1);
    await _print(tester, '1-abertura', seconds: 3);

    final DateTime deadline = DateTime.now().add(const Duration(minutes: 2));
    while (find.byType(LoginScreen).evaluate().isEmpty &&
        DateTime.now().isBefore(deadline)) {
      await _hold(tester, 1);
    }
    expect(find.byType(LoginScreen), findsOneWidget);
    final BuildContext context = rootNavigatorKey.currentContext!;
    final ProviderContainer container = ProviderScope.containerOf(
      context,
      listen: false,
    );
    await _hold(tester, 10);
    await _print(tester, '2-entrar');

    container.read(loginViewModelProvider.notifier).showRegisterScreen();
    await _hold(tester, 4);
    await _print(tester, '3-criar-conta');

    container.read(loginViewModelProvider.notifier).showForgotPasswordScreen();
    await _hold(tester, 4);
    await _print(tester, '4-esqueci-a-senha');
    debugPrint('PRINT_FIM');
  }, timeout: const Timeout(Duration(minutes: 8)));
}

Future<void> _print(
  WidgetTester tester,
  String name, {
  int seconds = 12,
}) async {
  debugPrint('PRINT:$name:');
  await _hold(tester, seconds);
}

Future<void> _hold(WidgetTester tester, int seconds) async {
  final DateTime end = DateTime.now().add(Duration(seconds: seconds));
  while (DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}
