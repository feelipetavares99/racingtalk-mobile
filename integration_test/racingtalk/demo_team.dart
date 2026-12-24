import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_riverpod/misc.dart';
import 'package:fluxer_app/features/team/data/team_api.dart';
import 'package:fluxer_app/features/team/domain/lap_telemetry.dart';
import 'package:fluxer_app/features/team/domain/team_models.dart';
import 'package:fluxer_app/features/team/providers/team_providers.dart';
import 'package:fluxer_app/shared/utils/guild_user_display.dart';

/// Shows the team screens with [DemoTeamApi] and made-up drivers.
List<Override> demoTeamOverrides({DemoTeamApi? api}) => <Override>[
  teamApiProvider.overrideWithValue(api ?? DemoTeamApi()),
  teamDriverProvider.overrideWith(
    (_, TeamDriverKey key) => GuildUserDisplay(
      displayName: 'Piloto ${key.userId}',
      accountDisplayName: 'Piloto ${key.userId}',
      avatarUrl: null,
      avatarColor: null,
    ),
  ),
];

/// A made-up team on a made-up track. Nothing here comes from a real lap.
class DemoTeamApi implements TeamApi {
  DemoTeamApi({this.enabled = true, this.sending = true});

  static const String channelId = 'demo';
  static const String driverOne = '1';
  static const String driverTwo = '2';
  static const String driverThree = '3';
  static const String fastLap = 'lap-fast';
  static const String slowLap = 'lap-slow';
  static const String _combo = 'demo-combo';
  static const String _track = 'Autódromo de exemplo';
  static const String _car = 'GT de exemplo';
  static const double _length = 4200;

  bool enabled;
  final bool sending;

  static final LapTelemetry fast = _drive(const <_Corner>[
    _Corner(at: 0.10, speed: 95, degrees: 95),
    _Corner(at: 0.24, speed: 150, degrees: 55),
    _Corner(at: 0.38, speed: 72, degrees: 120),
    _Corner(at: 0.52, speed: 125, degrees: -70),
    _Corner(at: 0.68, speed: 88, degrees: 100),
    _Corner(at: 0.84, speed: 110, degrees: 60),
  ]);

  static final LapTelemetry slow = _drive(const <_Corner>[
    _Corner(at: 0.10, speed: 98, degrees: 95),
    _Corner(at: 0.24, speed: 154, degrees: 55),
    _Corner(at: 0.38, speed: 64, degrees: 120, braking: 11),
    _Corner(at: 0.52, speed: 126, degrees: -70),
    _Corner(at: 0.68, speed: 83, degrees: 100, braking: 13),
    _Corner(at: 0.84, speed: 112, degrees: 60),
  ]);

  static int _ms(LapTelemetry lap) => (lap.lapSeconds * 1000).round();

  static List<int> _sectors(LapTelemetry lap) {
    final double one = LapTelemetry.at(lap.time, 0.33);
    final double two = LapTelemetry.at(lap.time, 0.66);
    return <int>[
      (one * 1000).round(),
      ((two - one) * 1000).round(),
      ((lap.lapSeconds - two) * 1000).round(),
    ];
  }

  static final TeamLap _fastLap = _lap(fastLap, driverOne, 7, fast);
  static final TeamLap _slowLap = _lap(slowLap, driverTwo, 4, slow);

  static TeamLap _lap(
    String id,
    String ownerId,
    int number,
    LapTelemetry telemetry, {
    int slowerMs = 0,
    bool valid = true,
  }) => TeamLap(
    lapId: id,
    ownerId: ownerId,
    sessionId: 'session-$ownerId',
    number: number,
    lapMs: _ms(telemetry) + slowerMs,
    valid: valid,
    hasTelemetry: true,
    comboKey: _combo,
    track: _track,
    car: _car,
    sectorsMs: _sectors(telemetry),
    fuelUsedL: 2.41 + number / 100,
    sessionType: 'Practice',
    date: DateTime.now(),
    conditions: const TrackConditions(
      airC: 24,
      trackC: 33,
      humidityPct: 55,
      windMs: 2.5,
      sky: 'Partly Cloudy',
    ),
  );

  @override
  Future<Map<String, String>> myTeams() async => const <String, String>{};

  @override
  Future<TeamInfo> info(String channelId) async => TeamInfo(
    available: true,
    exists: enabled,
    enabled: enabled,
    mode: TeamMode.team,
    canManage: true,
    isCoach: false,
    canUpload: true,
  );

  @override
  Future<bool> sendsLaps(String channelId) async => sending;

  @override
  Future<void> turnOn(String channelId, {required bool isNew}) async =>
      enabled = true;

  @override
  Future<List<TeamSession>> sessions(
    String channelId, {
    required DateTime since,
  }) async => <TeamSession>[
    _session(driverTwo, _ms(slow), 12, 22 * 60, trainingNow: true),
    _session(driverOne, _ms(fast), 31, 64 * 60),
    _session(driverThree, _ms(slow) + 731, 9, 17 * 60),
  ];

  TeamSession _session(
    String ownerId,
    int bestMs,
    int laps,
    int seconds, {
    bool trainingNow = false,
  }) => TeamSession(
    sessionId: 'session-$ownerId',
    ownerId: ownerId,
    laps: laps,
    drivingSeconds: seconds,
    trainingNow: trainingNow,
    startedAt: DateTime.now(),
    bestMs: bestMs,
    comboKey: _combo,
    track: _track,
    car: _car,
  );

  @override
  Future<TeamLapPage> laps(
    String channelId, {
    required String ownerId,
    String? comboKey,
    String? before,
  }) async => TeamLapPage(
    laps: ownerId == driverOne
        ? <TeamLap>[_fastLap]
        : <TeamLap>[
            _lap('lap-5', driverTwo, 5, slow, slowerMs: 214, valid: false),
            _slowLap,
            _lap('lap-3', driverTwo, 3, slow, slowerMs: 388),
          ],
    nextBefore: null,
  );

  @override
  Future<TeamLap> lap(String channelId, String lapId) async =>
      lapId == fastLap ? _fastLap : _slowLap;

  static final BestLap _best = BestLap(
    lapId: fastLap,
    ownerId: driverOne,
    lapMs: _ms(fast),
  );

  @override
  Future<List<TeamCombo>> combos(String channelId) async => <TeamCombo>[
    TeamCombo(
      key: _combo,
      lapCount: 52,
      track: _track,
      car: _car,
      lastDrivenAt: DateTime.now(),
      best: _best,
    ),
  ];

  @override
  Future<TeamRecords> records(String channelId, String comboKey) async {
    final List<int> one = _sectors(fast);
    final List<int> two = _sectors(slow);
    final List<IdealSector> ideal = <IdealSector>[
      for (int i = 0; i < one.length; i++)
        one[i] <= two[i]
            ? IdealSector(ms: one[i], ownerId: driverOne)
            : IdealSector(ms: two[i], ownerId: driverTwo),
    ];
    DriverRecord record(String ownerId, String lapId, int lapMs) =>
        DriverRecord(
          ownerId: ownerId,
          best: BestLap(lapId: lapId, ownerId: ownerId, lapMs: lapMs),
          date: DateTime.now(),
          sectorCount: 3,
        );
    return TeamRecords(
      drivers: <DriverRecord>[
        record(driverOne, fastLap, _ms(fast)),
        record(driverTwo, slowLap, _ms(slow)),
        record(driverThree, 'lap-three', _ms(slow) + 731),
      ],
      onlySelf: false,
      idealMs: ideal.fold<int>(
        0,
        (int sum, IdealSector sector) => sum + sector.ms,
      ),
      idealSectors: ideal,
    );
  }

  @override
  Future<LapTelemetry> telemetry(String channelId, String lapId) async =>
      lapId == fastLap ? fast : slow;

  /// Drives the made-up track: every corner limits the speed around it.
  static LapTelemetry _drive(List<_Corner> corners) {
    const int points = 1201;
    const double step = _length / (points - 1);
    const double topSpeed = 235 / 3.6;
    final Float64List time = Float64List(points);
    final Float64List speed = Float64List(points);
    final Float64List throttle = Float64List(points);
    final Float64List brake = Float64List(points);
    final Float64List gear = Float64List(points);
    final Float64List steering = Float64List(points);
    final Float64List x = Float64List(points);
    final Float64List y = Float64List(points);
    double heading = 0;
    for (int i = 0; i < points; i++) {
      double limit = topSpeed;
      double turn = 0;
      bool braking = false;
      for (final _Corner corner in corners) {
        final double distance = i * step - corner.at * _length;
        final double slowest = corner.speed / 3.6;
        final double pull = distance < 0 ? corner.braking : 5;
        final double reach = math.sqrt(
          slowest * slowest + 2 * pull * distance.abs(),
        );
        if (reach < limit) {
          limit = reach;
          braking = distance < 0;
        }
        turn += corner.degrees * math.exp(-distance * distance / (2 * 55 * 55));
      }
      speed[i] = limit * 3.6;
      brake[i] = braking ? 0.9 : 0;
      throttle[i] = braking ? 0 : 1;
      gear[i] = (1 + speed[i] / 40).floorToDouble().clamp(1, 6);
      steering[i] = turn;
      // 55 m * sqrt(2 * pi): the whole corner turns by its own angle.
      heading += turn * math.pi / 180 * step / (55 * math.sqrt(2 * math.pi));
      if (i > 0) {
        time[i] = time[i - 1] + step / ((speed[i] + speed[i - 1]) / 2 / 3.6);
        x[i] = x[i - 1] + step * math.cos(heading);
        y[i] = y[i - 1] + step * math.sin(heading);
      }
    }
    // Spreads what is missing for the drawing to close on itself.
    final double endX = x.last;
    final double endY = y.last;
    for (int i = 0; i < points; i++) {
      x[i] -= endX * i / (points - 1);
      y[i] -= endY * i / (points - 1);
    }
    return LapTelemetry(
      lapSeconds: time.last,
      time: time,
      speed: speed,
      throttle: throttle,
      brake: brake,
      gear: gear,
      steering: steering,
      x: x,
      y: y,
      lengthM: _length,
      officialCorners: corners.length,
      maxSpeed: speed.reduce(math.max),
      fuelUsedL: 2.45,
      absSeconds: 1.8,
      tyres: const <String, TyreData>{
        'LF': TyreData(temperatureC: 84, pressureKpa: 172),
        'RF': TyreData(temperatureC: 81, pressureKpa: 171),
        'LR': TyreData(temperatureC: 88, pressureKpa: 169),
        'RR': TyreData(temperatureC: 86, pressureKpa: 168),
      },
    );
  }
}

class _Corner {
  const _Corner({
    required this.at,
    required this.speed,
    required this.degrees,
    this.braking = 16,
  });

  /// Lap fraction of the slowest point.
  final double at;

  /// km/h
  final double speed;
  final double degrees;

  /// Deceleration into the corner, m/s².
  final double braking;
}
