import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fluxer_app/core/router/fluxer_router.dart';
import 'package:fluxer_app/features/auth/presentation/login_screen.dart';
import 'package:fluxer_app/features/auth/providers/login_view_model.dart';
import 'package:fluxer_app/features/team/domain/lap_comparison.dart';
import 'package:fluxer_app/features/team/presentation/driver_page.dart';
import 'package:fluxer_app/features/team/presentation/lap_page.dart';
import 'package:fluxer_app/features/team/presentation/team_page.dart';
import 'package:fluxer_app/features/team/presentation/widgets/lap_charts_tab.dart';
import 'package:fluxer_app/features/team/presentation/widgets/team_widgets.dart';
import 'package:fluxer_app/features/team/presentation/widgets/track_map.dart';
import 'package:fluxer_app/main.dart' as app;

import 'demo_team.dart';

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

    await _photographTeam();
  } on Object catch (error, stack) {
    stdout.writeln('PRINT_ERRO $error\n$stack');
  } finally {
    stdout.writeln('PRINT_FIM');
  }
}

/// The team screens need an account, so they show made-up laps.
Future<void> _photographTeam() async {
  const String channelId = DemoTeamApi.channelId;
  final Map<String, Widget> pages = <String, Widget>{
    '5-equipe-pilotos': const TeamPage(channelId: channelId, guildId: null),
    '6-equipe-recordes': const TeamPage(
      channelId: channelId,
      guildId: null,
      initialTab: 1,
    ),
    '7-equipe-treinos': const DriverPage(
      channelId: channelId,
      guildId: null,
      ownerId: DemoTeamApi.driverTwo,
    ),
    '8-volta-resumo': _lapPage(LapTab.summary),
    '12-volta-mapa': _lapPage(LapTab.summary),
    '9-volta-graficos': _lapPage(LapTab.charts),
    '10-volta-curva': _lapPage(LapTab.charts),
    '11-volta-dados': _lapPage(LapTab.data),
  };
  for (final MapEntry<String, Widget> page in pages.entries) {
    rootNavigatorKey.currentState!.push(
      teamRoute(
        ProviderScope(overrides: demoTeamOverrides(), child: page.value),
      ),
    );
    await _wait(4);
    if (page.key == '10-volta-curva') {
      final LapChartsTab charts = _find<LapChartsTab>()!;
      final TrackZone zone = charts.comparison!.biggestLosses().first.zone;
      charts.controller
        ..showZone(zone.number - 1, zone.start, zone.end)
        ..cursor.value = zone.apex;
      await _wait(1);
    }
    if (page.key == '12-volta-mapa') {
      final BuildContext map = _findElement<TrackMap>()!;
      await Scrollable.of(map).position.animateTo(
        Scrollable.of(map).position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
    await _photograph(page.key);
    rootNavigatorKey.currentState!.pop();
    await _wait(1);
  }
}

Widget _lapPage(LapTab tab) => LapPage(
  channelId: DemoTeamApi.channelId,
  guildId: null,
  lapId: DemoTeamApi.slowLap,
  initialTab: tab,
);

bool _isLoginVisible() => _find<LoginScreen>() != null;

T? _find<T extends Widget>() => _findElement<T>()?.widget as T?;

Element? _findElement<T extends Widget>() {
  final BuildContext? root = rootNavigatorKey.currentContext;
  if (root == null) {
    return null;
  }
  Element? found;
  void visit(Element element) {
    if (found != null) {
      return;
    }
    if (element.widget is T) {
      found = element;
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
