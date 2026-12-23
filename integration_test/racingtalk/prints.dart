import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fluxer_app/core/router/fluxer_router.dart';
import 'package:fluxer_app/features/auth/presentation/login_screen.dart';
import 'package:fluxer_app/features/auth/providers/login_view_model.dart';
import 'package:fluxer_app/main.dart' as app;

/// Starts the real app and walks through the signed-out screens so CI can
/// photograph the simulator. It never submits a form.
///
/// This is not a widget test: the app installs its own binding on startup, and
/// that fails when a test binding is already in place.
Future<void> main(List<String> args) async {
  debugPrint = (String? message, {int? wrapWidth}) =>
      stdout.writeln(message ?? '');
  WidgetsApp.debugAllowBannerOverride = false;
  unawaited(_walk());
  await app.main(args);
}

Future<void> _walk() async {
  try {
    _mark('1-abertura');
    // The app has to install its binding before the navigator key can be read.
    await _wait(3);
    final DateTime deadline = DateTime.now().add(const Duration(minutes: 3));
    while (!_isLoginVisible()) {
      if (DateTime.now().isAfter(deadline)) {
        _mark('sem-tela-de-entrar');
        return;
      }
      await _wait(1);
    }
    await _wait(8);
    final ProviderContainer container = ProviderScope.containerOf(
      rootNavigatorKey.currentContext!,
      listen: false,
    );
    _mark('2-entrar');
    await _wait(12);

    container.read(loginViewModelProvider.notifier).showRegisterScreen();
    await _wait(4);
    _mark('3-criar-conta');
    await _wait(12);

    container.read(loginViewModelProvider.notifier).showForgotPasswordScreen();
    await _wait(4);
    _mark('4-esqueci-a-senha');
    await _wait(12);
  } on Object catch (error, stack) {
    stdout.writeln('PRINT_ERRO $error\n$stack');
  } finally {
    stdout.writeln('PRINT_FIM');
  }
}

bool _isLoginVisible() {
  final BuildContext? root = rootNavigatorKey.currentContext;
  if (root == null) {
    return false;
  }
  bool found = false;
  void visit(Element element) {
    if (found) {
      return;
    }
    if (element.widget is LoginScreen) {
      found = true;
      return;
    }
    element.visitChildren(visit);
  }

  (root as Element).visitChildren(visit);
  return found;
}

void _mark(String name) => stdout.writeln('PRINT:$name:');

Future<void> _wait(int seconds) =>
    Future<void>.delayed(Duration(seconds: seconds));
