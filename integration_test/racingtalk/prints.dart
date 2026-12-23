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
    stdout.writeln('PRINT_PASTA:${Directory.systemTemp.path}');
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
    await _photograph('2-entrar');

    container.read(loginViewModelProvider.notifier).showRegisterScreen();
    await _wait(4);
    await _photograph('3-criar-conta');

    container.read(loginViewModelProvider.notifier).showForgotPasswordScreen();
    await _wait(4);
    await _photograph('4-esqueci-a-senha');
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

/// Holds the screen until CI creates the `<name>.ok` file in the temporary
/// folder of the app, because a simulator screenshot can take a minute.
Future<void> _photograph(String name) async {
  _mark(name);
  final File done = File('${Directory.systemTemp.path}/$name.ok');
  final DateTime deadline = DateTime.now().add(const Duration(minutes: 4));
  while (!done.existsSync() && DateTime.now().isBefore(deadline)) {
    await _wait(1);
  }
}

void _mark(String name) => stdout.writeln('PRINT:$name:');

Future<void> _wait(int seconds) =>
    Future<void>.delayed(Duration(seconds: seconds));
