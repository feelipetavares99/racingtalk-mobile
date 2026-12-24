import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:fluxer_app/features/team/domain/lap_comparison.dart';
import 'package:fluxer_app/features/team/domain/lap_telemetry.dart';
import 'package:fluxer_app/features/team/domain/team_models.dart';
import 'package:fluxer_app/features/team/presentation/team_texts.dart';

import '../../../integration_test/racingtalk/demo_team.dart';

Map<String, dynamic> _package({List<double>? time}) {
  const int points = 20;
  List<double> flat(double value) => List<double>.filled(points, value);
  return <String, dynamic>{
    'formato': 'lf.volta.v2',
    'contexto': <String, dynamic>{'comprimentoM': 4000, 'curvasOficiais': 5},
    'volta': <String, dynamic>{'tempo': 95.0},
    'canais': <String, dynamic>{
      'tempo':
          time ?? <double>[for (int i = 0; i < points; i++) i * 95 / 19],
      'velocidade': flat(150),
      'acelerador': flat(1),
      'freio': flat(0),
      'marcha': flat(4),
      'volante': flat(0),
    },
    'resumo': <String, dynamic>{
      'velMaxKmh': 150,
      'pneus': <String, dynamic>{
        'LF': <String, dynamic>{
          'temp': <double>[80, 82, 84],
          'pressaoMedia': 170,
        },
      },
    },
  };
}

void main() {
  final LapComparison comparison = LapComparison(
    DemoTeamApi.slow,
    DemoTeamApi.fast,
  );

  test('finds one zone per corner, covering the whole lap', () {
    expect(comparison.zones, hasLength(6));
    expect(comparison.zones.first.zone.start, 0);
    expect(comparison.zones.last.zone.end, 1);
    expect(comparison.zones[2].zone.apex, closeTo(0.38, 0.01));
    for (int i = 1; i < comparison.zones.length; i++) {
      expect(comparison.zones[i].zone.start, comparison.zones[i - 1].zone.end);
    }
  });

  test('the time lost in the zones adds up to the gap between the laps', () {
    final double sum = comparison.zones.fold<double>(
      0,
      (double sum, ZoneDifference zone) => sum + zone.lostSeconds,
    );
    expect(sum, closeTo(comparison.gapSeconds, 1e-6));
    expect(
      comparison.gapSeconds,
      closeTo(DemoTeamApi.slow.lapSeconds - DemoTeamApi.fast.lapSeconds, 1e-6),
    );
  });

  test('says where the most time went and what was different', () {
    final ZoneDifference worst = comparison.biggestLosses().first;
    expect(worst.zone.number, 3);
    expect(worst.minSpeedKmh, closeTo(-8, 0.5));
    expect(worst.brakeLaterM, lessThan(-20));
    expect(
      const TeamTexts(portuguese: true).zoneDetails(worst),
      matches(r'^Freou \d+ m antes e passou 8 km/h mais devagar'),
    );
  });

  test('a lap against itself has no losses', () {
    final LapComparison same = LapComparison(
      DemoTeamApi.fast,
      DemoTeamApi.fast,
    );
    expect(same.gapSeconds, 0);
    expect(same.biggestLosses(), isEmpty);
  });

  test('laps recorded with a different number of points still compare', () {
    Float64List half(Float64List values) => Float64List.fromList(<double>[
      for (int i = 0; i < values.length; i += 2) values[i],
    ]);
    final LapTelemetry fast = DemoTeamApi.fast;
    final LapTelemetry coarse = LapTelemetry(
      lapSeconds: fast.lapSeconds,
      time: half(fast.time),
      speed: half(fast.speed),
      throttle: half(fast.throttle),
      brake: half(fast.brake),
      gear: half(fast.gear),
      steering: half(fast.steering),
    );
    expect(LapComparison(coarse, fast).gapSeconds.abs(), lessThan(0.001));
  });

  test('reads the stored file, compressed without a header', () {
    final List<int> bytes = ZLibEncoder(
      raw: true,
    ).convert(utf8.encode(jsonEncode(_package())));
    final LapTelemetry lap = LapTelemetry.decode(Uint8List.fromList(bytes));
    expect(lap.points, 20);
    expect(lap.lengthM, 4000);
    expect(lap.officialCorners, 5);
    expect(lap.hasMap, isFalse);
    expect(lap.tyres['LF']!.temperatureC, 82);
    expect(trackZones(lap), isEmpty);
  });

  test('a lap without corners is compared in equal parts', () {
    final LapTelemetry fast = LapTelemetry.fromJson(_package());
    final LapTelemetry slow = LapTelemetry.fromJson(
      _package(time: <double>[for (int i = 0; i < 20; i++) i * 96 / 19]),
    );
    final LapComparison comparison = LapComparison(slow, fast);
    expect(comparison.zones, hasLength(6));
    expect(comparison.zonesAreCorners, isFalse);
    expect(comparison.biggestLosses(), hasLength(3));
  });

  test('refuses a file with missing points or another format', () {
    expect(
      () => LapTelemetry.fromJson(
        _package(time: <double>[for (int i = 0; i < 15; i++) i.toDouble()]),
      ),
      throwsA(isA<LapFormatException>()),
    );
    expect(
      () => LapTelemetry.fromJson(_package()..['formato'] = 'other'),
      throwsA(isA<LapFormatException>()),
    );
  });

  test('numbers follow the language, temperatures show both units', () {
    const TeamTexts pt = TeamTexts(portuguese: true);
    const TeamTexts en = TeamTexts(portuguese: false);
    expect(pt.lapTime(101234), '1:41,234');
    expect(en.lapTime(101234), '1:41.234');
    expect(pt.lapTime(null), '–');
    expect(pt.signedSeconds(0.842), '+0,842 s');
    expect(pt.signedSeconds(-0.5), '−0,500 s');
    expect(pt.duration(3900), '1 h 05 min');
    expect(pt.temperature(24), '24 °C / 75 °F');
    expect(pt.temperature(null), 'Não registrado');
    expect(pt.skyName(null), 'Não registrado');
  });

  test('the ideal lap needs the same sectors from every driver', () {
    TeamRecords records(int otherSectors, {String scope = 'all'}) =>
        TeamRecords.fromJson(<String, dynamic>{
          'scope': scope,
          'drivers': <Map<String, dynamic>>[
            for (final (String id, int sectors) in <(String, int)>[
              ('1', 2),
              ('2', otherSectors),
            ])
              <String, dynamic>{
                'owner_id': id,
                'best': <String, dynamic>{'lap_id': 'l$id', 'lap_ms': 90000},
                'sectors': <Map<String, dynamic>>[
                  for (int i = 0; i < sectors; i++)
                    <String, dynamic>{'ms': 45000, 'lap_id': 'l$id'},
                ],
              },
          ],
          'team_ideal': <String, dynamic>{
            'ms': 89000,
            'sectors': <Map<String, dynamic>>[
              <String, dynamic>{'ms': 44500, 'lap_id': 'l1', 'owner_id': '1'},
              <String, dynamic>{'ms': 44500, 'lap_id': 'l2', 'owner_id': '2'},
            ],
          },
        });
    expect(records(2).hasIdeal, isTrue);
    expect(records(3).hasIdeal, isFalse);
    expect(records(2, scope: 'self').hasIdeal, isFalse);
  });
}
