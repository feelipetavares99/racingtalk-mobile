import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:fluxer_app/features/team/domain/team_models.dart';

class LapFormatException implements Exception {
  const LapFormatException(this.message);

  final String message;

  @override
  String toString() => 'LapFormatException: $message';
}

class TyreData {
  const TyreData({this.temperatureC, this.pressureKpa});

  final double? temperatureC;
  final double? pressureKpa;
}

/// The recorded channels of one lap (open format `lf.volta.v2`). Every channel
/// has [points] values; index i is the point at lap fraction i / (points - 1).
class LapTelemetry {
  const LapTelemetry({
    required this.lapSeconds,
    required this.time,
    required this.speed,
    required this.throttle,
    required this.brake,
    required this.gear,
    required this.steering,
    this.x,
    this.y,
    this.lengthM,
    this.officialCorners,
    this.maxSpeed,
    this.fuelUsedL,
    this.absSeconds,
    this.tyres = const <String, TyreData>{},
  });

  factory LapTelemetry.fromJson(Json json) {
    if (json['formato'] != 'lf.volta.v2') {
      throw const LapFormatException('unknown format');
    }
    final Object? channels = json['canais'];
    final Object? lap = json['volta'];
    if (channels is! Json || lap is! Json) {
      throw const LapFormatException('missing channels');
    }
    final Float64List time = _channel(channels['tempo']);
    if (time.length < 10) {
      throw const LapFormatException('too few points');
    }
    Float64List needed(String name) {
      final Float64List values = _channel(channels[name]);
      if (values.length != time.length) {
        throw LapFormatException('bad channel $name');
      }
      return values;
    }

    Float64List? optional(String name) {
      if (channels[name] is! List) {
        return null;
      }
      final Float64List values = _channel(channels[name]);
      return values.length == time.length ? values : null;
    }

    final Object? context = json['contexto'];
    final Object? summary = json['resumo'];
    final Json contextMap = context is Json
        ? context
        : const <String, dynamic>{};
    final Json summaryMap = summary is Json
        ? summary
        : const <String, dynamic>{};
    final Float64List? x = optional('x');
    final Float64List? y = optional('y');
    final Object? fuel = summaryMap['combustivel'];
    final Object? abs = summaryMap['abs'];
    return LapTelemetry(
      lapSeconds: _finite(lap['tempo']) ?? time.last,
      time: time,
      speed: needed('velocidade'),
      throttle: needed('acelerador'),
      brake: needed('freio'),
      gear: needed('marcha'),
      steering: needed('volante'),
      x: y == null ? null : x,
      y: x == null ? null : y,
      lengthM: _finite(contextMap['comprimentoM']),
      officialCorners: _finite(contextMap['curvasOficiais'])?.round(),
      maxSpeed: _finite(summaryMap['velMaxKmh']),
      fuelUsedL: fuel is Json ? _finite(fuel['consumoL']) : null,
      absSeconds: abs is Json ? _finite(abs['tempoS']) : null,
      tyres: _tyres(summaryMap['pneus']),
    );
  }

  /// Reads the stored file: raw deflate over JSON.
  factory LapTelemetry.decode(Uint8List bytes) {
    final Object? json = jsonDecode(
      utf8.decode(ZLibDecoder(raw: true).convert(bytes)),
    );
    if (json is! Json) {
      throw const LapFormatException('not an object');
    }
    return LapTelemetry.fromJson(json);
  }

  final double lapSeconds;

  /// Seconds since the line.
  final Float64List time;

  /// km/h
  final Float64List speed;

  /// 0..1
  final Float64List throttle;

  /// 0..1
  final Float64List brake;
  final Float64List gear;

  /// Degrees, positive to the left.
  final Float64List steering;

  /// Metres east and north of the track origin; both or none.
  final Float64List? x;
  final Float64List? y;
  final double? lengthM;
  final int? officialCorners;
  final double? maxSpeed;
  final double? fuelUsedL;
  final double? absSeconds;

  /// By wheel: LF, RF, LR, RR.
  final Map<String, TyreData> tyres;

  int get points => time.length;
  bool get hasMap => x != null && y != null;

  /// The value of [channel] at a lap fraction, between the two nearest points.
  static double at(Float64List channel, double fraction) {
    final double position = fraction.clamp(0.0, 1.0) * (channel.length - 1);
    final int low = position.floor();
    final int high = math.min(low + 1, channel.length - 1);
    return channel[low] + (channel[high] - channel[low]) * (position - low);
  }

  /// The recorded value at the nearest point, for channels that jump.
  static double nearest(Float64List channel, double fraction) =>
      channel[(fraction.clamp(0.0, 1.0) * (channel.length - 1)).round()];
}

double? _finite(Object? value) =>
    value is num && value.isFinite ? value.toDouble() : null;

Float64List _channel(Object? value) {
  if (value is! List) {
    throw const LapFormatException('missing channel');
  }
  final Float64List out = Float64List(value.length);
  for (int i = 0; i < value.length; i++) {
    final double? number = _finite(value[i]);
    if (number == null) {
      throw const LapFormatException('bad number');
    }
    out[i] = number;
  }
  return out;
}

Map<String, TyreData> _tyres(Object? value) {
  if (value is! Json) {
    return const <String, TyreData>{};
  }
  final Map<String, TyreData> tyres = <String, TyreData>{};
  for (final String wheel in const <String>['LF', 'RF', 'LR', 'RR']) {
    final Object? tyre = value[wheel];
    if (tyre is! Json) {
      continue;
    }
    final Object? temperatures = tyre['temp'];
    final List<double> values = <double>[
      if (temperatures is List)
        for (final Object? item in temperatures)
          if (_finite(item) case final double number) number,
    ];
    tyres[wheel] = TyreData(
      temperatureC: values.isEmpty
          ? null
          : values.reduce((double a, double b) => a + b) / values.length,
      pressureKpa: _finite(tyre['pressaoMedia']),
    );
  }
  return tyres;
}
