import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fluxer_app/features/team/domain/team_models.dart';
import 'package:fluxer_app/features/team/presentation/driver_page.dart';
import 'package:fluxer_app/features/team/presentation/lap_page.dart';
import 'package:fluxer_app/features/team/presentation/team_page.dart';
import 'package:fluxer_app/features/team/presentation/widgets/lap_chart.dart';

import '../../../integration_test/racingtalk/demo_team.dart';
import '../../helpers/pump_fluxer_app.dart';

const String _channel = DemoTeamApi.channelId;

Future<void> _pump(
  WidgetTester tester,
  Widget page, {
  DemoTeamApi? api,
}) async {
  tester.view
    ..physicalSize = const Size(393 * 3, 852 * 3)
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    pumpFluxerApp(
      child: page,
      locale: const Locale('pt', 'BR'),
      overrides: demoTeamOverrides(api: api),
    ),
  );
  for (int i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

class _EmptyFirstPageApi extends DemoTeamApi {
  @override
  Future<TeamLapPage> laps(
    String channelId, {
    required String ownerId,
    String? comboKey,
    String? before,
  }) async => before == null
      ? const TeamLapPage(laps: <TeamLap>[], nextBefore: 'older')
      : await super.laps(channelId, ownerId: ownerId, before: before);
}

Future<void> _settle(WidgetTester tester) async {
  for (int i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('drivers open their laps, a lap opens the analysis', (
    WidgetTester tester,
  ) async {
    await _pump(tester, const TeamPage(channelId: _channel, guildId: null));
    expect(find.text('Treinando agora'), findsOneWidget);
    await tester.tap(find.text('Piloto 2'));
    await _settle(tester);
    expect(find.byType(DriverPage), findsOneWidget);

    await tester.tap(find.text('Analisar a melhor volta'));
    await _settle(tester);
    expect(find.text('Análise da volta'), findsOneWidget);
    expect(find.textContaining('mais lenta'), findsOneWidget);
    expect(find.text('Curva 3'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tapping a loss opens that corner in the charts', (
    WidgetTester tester,
  ) async {
    await _pump(
      tester,
      const LapPage(
        channelId: _channel,
        guildId: null,
        lapId: DemoTeamApi.slowLap,
      ),
    );
    await tester.tap(find.text('Curva 3'));
    await _settle(tester);
    final LapChart speed = tester.widget(find.byType(LapChart).first);
    expect(speed.controller.zone, 2);
    expect(speed.controller.start, greaterThan(0));

    await tester.tap(find.text('Volta toda'));
    await _settle(tester);
    expect(speed.controller.start, 0);

    await tester.drag(
      find.byType(LapGestures).first,
      const Offset(120, 0),
      touchSlopX: 40,
    );
    await _settle(tester);
    expect(speed.controller.cursor.value, isNotNull);
    expect(find.textContaining('km/h'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the data tab shows both temperature units', (
    WidgetTester tester,
  ) async {
    await _pump(
      tester,
      const LapPage(
        channelId: _channel,
        guildId: null,
        lapId: DemoTeamApi.slowLap,
        initialTab: LapTab.data,
      ),
    );
    expect(find.text('33 °C / 91 °F'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('records list everyone and the ideal lap', (
    WidgetTester tester,
  ) async {
    await _pump(
      tester,
      const TeamPage(channelId: _channel, guildId: null, initialTab: 1),
    );
    expect(find.text('Piloto 3'), findsOneWidget);
    expect(find.text('Volta ideal da equipe'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a manager turns the team on with one button', (
    WidgetTester tester,
  ) async {
    final DemoTeamApi api = DemoTeamApi(enabled: false);
    await _pump(
      tester,
      const TeamPage(channelId: _channel, guildId: null),
      api: api,
    );
    await tester.tap(find.text('Ligar a Equipe'));
    await _settle(tester);
    expect(api.enabled, isTrue);
    expect(find.text('Pilotos'), findsOneWidget);
  });

  testWidgets('a driver whose laps are far back in the list still shows them', (
    WidgetTester tester,
  ) async {
    await _pump(
      tester,
      const DriverPage(
        channelId: _channel,
        guildId: null,
        ownerId: DemoTeamApi.driverTwo,
      ),
      api: _EmptyFirstPageApi(),
    );
    expect(find.text('Analisar a melhor volta'), findsOneWidget);
  });

  testWidgets('who does not send laps yet learns how to', (
    WidgetTester tester,
  ) async {
    await _pump(
      tester,
      const TeamPage(channelId: _channel, guildId: null),
      api: DemoTeamApi(sending: false),
    );
    expect(find.textContaining('RacingTalk do PC'), findsOneWidget);
  });

  testWidgets('nothing overflows on a small phone with large text', (
    WidgetTester tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    for (final LapTab tab in LapTab.values) {
      await _pump(
        tester,
        MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 640),
            textScaler: TextScaler.linear(1.3),
          ),
          child: Center(
            child: SizedBox(
              width: 320,
              height: 640,
              child: LapPage(
                key: ValueKey<LapTab>(tab),
                channelId: _channel,
                guildId: null,
                lapId: DemoTeamApi.slowLap,
                initialTab: tab,
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull, reason: '$tab');
    }
  });
}
