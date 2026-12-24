import 'dart:math' as math;
import 'dart:typed_data';

import 'package:fluxer_app/features/team/domain/lap_telemetry.dart';

/// Speed has to change this much, in km/h, for a corner to count as one.
const double _cornerSpeedStep = 8;
const double _brakeOn = 0.05;
const double _fullThrottle = 0.95;

/// A stretch of the lap around one slow point.
class TrackZone {
  const TrackZone({
    required this.number,
    required this.start,
    required this.apex,
    required this.end,
  });

  final int number;

  /// Lap fractions; the zones cover the whole lap without gaps.
  final double start;
  final double apex;
  final double end;
}

/// What the lap did differently in one zone. Positive [lostSeconds] is time
/// lost to the other lap.
class ZoneDifference {
  const ZoneDifference({
    required this.zone,
    required this.lostSeconds,
    required this.minSpeedKmh,
    this.brakeLaterM,
    this.throttleLaterM,
  });

  final TrackZone zone;
  final double lostSeconds;

  /// Lowest speed minus the other lap's: negative is slower.
  final double minSpeedKmh;

  /// Metres: positive braked later, negative earlier.
  final double? brakeLaterM;

  /// Metres: positive reached full throttle later, negative earlier.
  final double? throttleLaterM;
}

/// The zones of a lap, found from the points where the speed bottoms out.
List<TrackZone> trackZones(LapTelemetry lap) {
  final Float64List speed = _smooth(lap.speed);
  final int last = speed.length - 1;
  final List<int> slow = <int>[];
  bool falling = true;
  int extreme = 0;
  for (int i = 1; i <= last; i++) {
    if (falling) {
      if (speed[i] <= speed[extreme]) {
        extreme = i;
      } else if (speed[i] - speed[extreme] >= _cornerSpeedStep) {
        // The line is not a corner even when the lap starts accelerating.
        if (extreme > 0) {
          slow.add(extreme);
        }
        falling = false;
        extreme = i;
      }
    } else if (speed[i] >= speed[extreme]) {
      extreme = i;
    } else if (speed[extreme] - speed[i] >= _cornerSpeedStep) {
      falling = true;
      extreme = i;
    }
  }
  if (slow.isEmpty) {
    return const <TrackZone>[];
  }
  final List<int> edges = <int>[0];
  for (int k = 0; k + 1 < slow.length; k++) {
    int fastest = slow[k];
    for (int i = slow[k]; i <= slow[k + 1]; i++) {
      if (speed[i] > speed[fastest]) {
        fastest = i;
      }
    }
    edges.add(fastest);
  }
  edges.add(last);
  return <TrackZone>[
    for (int k = 0; k < slow.length; k++)
      TrackZone(
        number: k + 1,
        start: edges[k] / last,
        apex: slow[k] / last,
        end: edges[k + 1] / last,
      ),
  ];
}

/// For a lap driven without slowing down, such as on an oval.
List<TrackZone> _equalParts(int count) => <TrackZone>[
  for (int i = 0; i < count; i++)
    TrackZone(
      number: i + 1,
      start: i / count,
      apex: (i + 0.5) / count,
      end: (i + 1) / count,
    ),
];

Float64List _smooth(Float64List values) {
  final int half = math.max(1, values.length ~/ 400);
  final Float64List out = Float64List(values.length);
  for (int i = 0; i < values.length; i++) {
    final int from = math.max(0, i - half);
    final int to = math.min(values.length - 1, i + half);
    double sum = 0;
    for (int j = from; j <= to; j++) {
      sum += values[j];
    }
    out[i] = sum / (to - from + 1);
  }
  return out;
}

/// Two laps of the same track, point by point.
class LapComparison {
  factory LapComparison(LapTelemetry lap, LapTelemetry other) {
    final int points = lap.points;
    final Float64List delta = Float64List(points);
    for (int i = 0; i < points; i++) {
      delta[i] = lap.time[i] - LapTelemetry.at(other.time, i / (points - 1));
    }
    final List<TrackZone> corners = trackZones(other);
    final List<TrackZone> zones = corners.isEmpty ? _equalParts(6) : corners;
    return LapComparison._(
      lap: lap,
      other: other,
      delta: delta,
      zones: <ZoneDifference>[
        for (final TrackZone zone in zones)
          _difference(zone, lap, other, delta),
      ],
      zonesAreCorners:
          corners.isNotEmpty &&
          corners.length == (other.officialCorners ?? lap.officialCorners),
    );
  }

  const LapComparison._({
    required this.lap,
    required this.other,
    required this.delta,
    required this.zones,
    required this.zonesAreCorners,
  });

  final LapTelemetry lap;
  final LapTelemetry other;

  /// Seconds behind the other lap at each point: positive is slower.
  final Float64List delta;

  /// In track order. Their lost time adds up to [gapSeconds].
  final List<ZoneDifference> zones;

  /// Whether there is one zone for each official corner of the track.
  final bool zonesAreCorners;

  double get gapSeconds => delta.last;

  /// Where the most time was lost, worst first.
  List<ZoneDifference> biggestLosses({int max = 3, double atLeast = 0.02}) =>
      (zones
              .where((ZoneDifference zone) => zone.lostSeconds >= atLeast)
              .toList()
            ..sort(
              (ZoneDifference a, ZoneDifference b) =>
                  b.lostSeconds.compareTo(a.lostSeconds),
            ))
          .take(max)
          .toList();
}

ZoneDifference _difference(
  TrackZone zone,
  LapTelemetry lap,
  LapTelemetry other,
  Float64List delta,
) {
  final double? length = lap.lengthM ?? other.lengthM;
  double? metres(double? a, double? b) =>
      a == null || b == null || length == null ? null : (a - b) * length;
  return ZoneDifference(
    zone: zone,
    lostSeconds:
        LapTelemetry.at(delta, zone.end) - LapTelemetry.at(delta, zone.start),
    minSpeedKmh: _lowest(lap, zone).speed - _lowest(other, zone).speed,
    brakeLaterM: metres(_brakePoint(lap, zone), _brakePoint(other, zone)),
    throttleLaterM: metres(
      _throttlePoint(lap, zone),
      _throttlePoint(other, zone),
    ),
  );
}

(int, int) _range(LapTelemetry lap, TrackZone zone) => (
  (zone.start * (lap.points - 1)).round(),
  (zone.end * (lap.points - 1)).round(),
);

({int index, double speed}) _lowest(LapTelemetry lap, TrackZone zone) {
  final (int from, int to) = _range(lap, zone);
  int slowest = from;
  for (int i = from; i <= to; i++) {
    if (lap.speed[i] < lap.speed[slowest]) {
      slowest = i;
    }
  }
  return (index: slowest, speed: lap.speed[slowest]);
}

/// Where the brake was first pressed before the slowest point of the zone.
double? _brakePoint(LapTelemetry lap, TrackZone zone) {
  final (int from, _) = _range(lap, zone);
  final int slowest = _lowest(lap, zone).index;
  for (int i = from; i <= slowest; i++) {
    if (lap.brake[i] >= _brakeOn) {
      // Already on the brake when the zone starts: the onset is elsewhere.
      return i == from ? null : i / (lap.points - 1);
    }
  }
  return null;
}

/// Where full throttle was first reached after the slowest point of the zone.
double? _throttlePoint(LapTelemetry lap, TrackZone zone) {
  final (_, int to) = _range(lap, zone);
  final int slowest = _lowest(lap, zone).index;
  for (int i = slowest; i <= to; i++) {
    if (lap.throttle[i] >= _fullThrottle) {
      return i / (lap.points - 1);
    }
  }
  return null;
}
