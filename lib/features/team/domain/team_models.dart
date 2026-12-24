/// What the team telemetry routes of the RacingTalk server answer. Field names
/// follow the server; only what the phone shows is read.
library;

typedef Json = Map<String, dynamic>;

double? _number(Object? value) {
  if (value is! num) {
    return null;
  }
  final double number = value.toDouble();
  return number.isFinite ? number : null;
}

int? _integer(Object? value) => _number(value)?.round();

String? _text(Object? value) {
  if (value is! String) {
    return null;
  }
  final String trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}

DateTime? _date(Object? value) =>
    value is String ? DateTime.tryParse(value)?.toLocal() : null;

Json? _object(Object? value) => value is Json ? value : null;

List<Json> jsonObjects(Object? value) => value is List
    ? value.whereType<Json>().toList(growable: false)
    : const <Json>[];

enum TeamMode { team, classroom }

/// What the server says about one text channel.
class TeamInfo {
  const TeamInfo({
    required this.available,
    required this.exists,
    required this.enabled,
    required this.mode,
    required this.canManage,
    required this.isCoach,
    required this.canUpload,
  });

  factory TeamInfo.fromJson(Json json) {
    final Json? base = _object(json['base']);
    final Json viewer = _object(json['viewer']) ?? const <String, dynamic>{};
    return TeamInfo(
      available: json['available'] == true,
      exists: base != null,
      enabled: base?['enabled'] == true,
      mode: base?['mode'] == 'turma' ? TeamMode.classroom : TeamMode.team,
      canManage: viewer['can_manage'] == true,
      isCoach: viewer['is_coach'] == true,
      canUpload: viewer['can_upload_after_age_check'] == true,
    );
  }

  final bool available;

  /// False when nobody has turned this channel into a team yet.
  final bool exists;
  final bool enabled;
  final TeamMode mode;
  final bool canManage;
  final bool isCoach;
  final bool canUpload;

  bool get isOn => available && enabled;
  bool get canOffer => available && !enabled && canManage;
}

class TrackConditions {
  const TrackConditions({
    this.airC,
    this.trackC,
    this.humidityPct,
    this.windMs,
    this.sky,
  });

  static TrackConditions? fromJson(Object? value) {
    final Json? json = _object(value);
    if (json == null) {
      return null;
    }
    final TrackConditions conditions = TrackConditions(
      airC: _number(json['air_c']),
      trackC: _number(json['track_c']),
      humidityPct: _number(json['humidity_pct']),
      windMs: _number(json['wind_ms']),
      sky: _text(json['sky']),
    );
    return conditions.isEmpty ? null : conditions;
  }

  final double? airC;
  final double? trackC;
  final double? humidityPct;
  final double? windMs;
  final String? sky;

  bool get isEmpty =>
      airC == null &&
      trackC == null &&
      humidityPct == null &&
      windMs == null &&
      sky == null;
}

class TeamSession {
  const TeamSession({
    required this.sessionId,
    required this.ownerId,
    required this.laps,
    required this.drivingSeconds,
    required this.trainingNow,
    this.startedAt,
    this.bestMs,
    this.comboKey,
    this.track,
    this.car,
  });

  factory TeamSession.fromJson(Json json) => TeamSession(
    sessionId: json['session_id'] as String,
    ownerId: json['owner_id'] as String,
    laps: _integer(json['laps']) ?? 0,
    drivingSeconds: _integer(json['driving_s']) ?? 0,
    trainingNow: json['training_now'] == true,
    startedAt: _date(json['started_at']),
    bestMs: _integer(json['best_ms']),
    comboKey: _text(json['combo_key']),
    track: _text(json['track_label']),
    car: _text(json['car_label']),
  );

  final String sessionId;
  final String ownerId;
  final int laps;
  final int drivingSeconds;
  final bool trainingNow;
  final DateTime? startedAt;
  final int? bestMs;
  final String? comboKey;
  final String? track;
  final String? car;

  /// Track and car; the labels stand in when the key is missing.
  String get combo => comboKey ?? '${track ?? ''}\u0000${car ?? ''}';
}

class TeamLap {
  const TeamLap({
    required this.lapId,
    required this.ownerId,
    required this.sessionId,
    required this.number,
    required this.lapMs,
    required this.valid,
    required this.hasTelemetry,
    this.comboKey,
    this.track,
    this.car,
    this.sectorsMs = const <int>[],
    this.fuelUsedL,
    this.sessionType,
    this.date,
    this.conditions,
    this.trackLengthM,
  });

  factory TeamLap.fromJson(Json json) => TeamLap(
    lapId: json['lap_id'] as String,
    ownerId: json['owner_id'] as String,
    sessionId: json['session_id'] as String,
    number: _integer(json['lap_number']) ?? 0,
    lapMs: _integer(json['lap_ms']) ?? 0,
    valid: json['valid'] == true,
    hasTelemetry: json['has_package'] == true,
    comboKey: _text(json['combo_key']),
    track: _text(json['track_label']),
    car: _text(json['car_label']),
    sectorsMs: <int>[
      if (json['sector_ms'] case final List<dynamic> sectors)
        for (final Object? sector in sectors)
          if (_integer(sector) case final int ms) ms,
    ],
    fuelUsedL: _number(json['fuel_used_l']),
    sessionType: _text(json['session_type']),
    date: _date(json['session_date']),
    conditions: TrackConditions.fromJson(json['conditions']),
    trackLengthM: _number(json['track_length_m']),
  );

  final String lapId;
  final String ownerId;
  final String sessionId;
  final int number;
  final int lapMs;
  final bool valid;

  /// Without it the server holds only the times of the lap.
  final bool hasTelemetry;
  final String? comboKey;
  final String? track;
  final String? car;
  final List<int> sectorsMs;
  final double? fuelUsedL;
  final String? sessionType;
  final DateTime? date;
  final TrackConditions? conditions;
  final double? trackLengthM;
}

class TeamLapPage {
  const TeamLapPage({required this.laps, required this.nextBefore});

  final List<TeamLap> laps;
  final String? nextBefore;
}

/// A lap known only by its time and driver, as the lists of bests give it.
class BestLap {
  const BestLap({
    required this.lapId,
    required this.ownerId,
    required this.lapMs,
  });

  static BestLap? fromJson(Object? value) {
    final Json? json = _object(value);
    final int? lapMs = _integer(json?['lap_ms']);
    if (json == null || lapMs == null) {
      return null;
    }
    return BestLap(
      lapId: json['lap_id'] as String,
      ownerId: json['owner_id'] as String,
      lapMs: lapMs,
    );
  }

  final String lapId;
  final String ownerId;
  final int lapMs;
}

/// One track with one car.
class TeamCombo {
  const TeamCombo({
    required this.key,
    required this.lapCount,
    this.track,
    this.car,
    this.lastDrivenAt,
    this.best,
    this.reference,
  });

  factory TeamCombo.fromJson(Json json) => TeamCombo(
    key: json['combo_key'] as String,
    lapCount: _integer(json['lap_count']) ?? 0,
    track: _text(json['track_label']),
    car: _text(json['car_label']),
    lastDrivenAt: _date(json['last_driven_at']),
    best: BestLap.fromJson(json['best']),
    reference: BestLap.fromJson(json['main_ref']),
  );

  final String key;
  final int lapCount;
  final String? track;
  final String? car;
  final DateTime? lastDrivenAt;
  final BestLap? best;

  /// The lap a coach picked as the one to follow.
  final BestLap? reference;
}

class DriverRecord {
  const DriverRecord({
    required this.ownerId,
    this.best,
    this.date,
    this.sectorCount = 0,
  });

  factory DriverRecord.fromJson(Json json) {
    final String ownerId = json['owner_id'] as String;
    final Json? best = _object(json['best']);
    final int? lapMs = _integer(best?['lap_ms']);
    return DriverRecord(
      ownerId: ownerId,
      best: best == null || lapMs == null
          ? null
          : BestLap(
              lapId: best['lap_id'] as String,
              ownerId: ownerId,
              lapMs: lapMs,
            ),
      date: _date(best?['session_date']),
      sectorCount: jsonObjects(json['sectors']).length,
    );
  }

  final String ownerId;
  final BestLap? best;
  final DateTime? date;
  final int sectorCount;
}

class IdealSector {
  const IdealSector({required this.ms, required this.ownerId});

  final int ms;
  final String ownerId;
}

class TeamRecords {
  const TeamRecords({
    required this.drivers,
    required this.onlySelf,
    this.idealMs,
    this.idealSectors = const <IdealSector>[],
  });

  factory TeamRecords.fromJson(Json json) {
    final Json? ideal = _object(json['team_ideal']);
    final List<DriverRecord> drivers =
        jsonObjects(
            json['drivers'],
          ).map(DriverRecord.fromJson).where((d) => d.best != null).toList()
          ..sort((a, b) => a.best!.lapMs.compareTo(b.best!.lapMs));
    return TeamRecords(
      drivers: drivers,
      onlySelf: json['scope'] == 'self',
      idealMs: _integer(ideal?['ms']),
      idealSectors: <IdealSector>[
        for (final Json sector in jsonObjects(ideal?['sectors']))
          IdealSector(
            ms: _integer(sector['ms']) ?? 0,
            ownerId: sector['owner_id'] as String,
          ),
      ],
    );
  }

  /// Fastest first; only drivers with a best lap.
  final List<DriverRecord> drivers;

  /// In a class, a student sees only their own record.
  final bool onlySelf;
  final int? idealMs;
  final List<IdealSector> idealSectors;

  /// The sum means something only when every driver has the same sectors.
  bool get hasIdeal =>
      !onlySelf &&
      idealMs != null &&
      idealSectors.isNotEmpty &&
      drivers.every(
        (DriverRecord driver) =>
            driver.sectorCount == 0 ||
            driver.sectorCount == idealSectors.length,
      );
}
