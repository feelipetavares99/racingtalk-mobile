import 'package:fluxer_app/features/team/domain/team_models.dart';

class DriverCardData {
  const DriverCardData({
    required this.ownerId,
    required this.latest,
    required this.trainingNow,
    required this.weekLaps,
    required this.weekSeconds,
    this.bestMs,
  });

  final String ownerId;
  final TeamSession latest;

  /// Best lap on the track and car of [latest], never from another one.
  final int? bestMs;
  final bool trainingNow;
  final int weekLaps;
  final int weekSeconds;
}

/// Monday 00:00 in local time.
DateTime weekStart(DateTime now) =>
    DateTime(now.year, now.month, now.day - (now.weekday - DateTime.monday));

final DateTime _never = DateTime.fromMillisecondsSinceEpoch(0);

/// One card per driver: whoever is training now first, then the most recent.
List<DriverCardData> driverCards(
  List<TeamSession> sessions, {
  required DateTime now,
}) {
  final DateTime since = weekStart(now);
  final Map<String, List<TeamSession>> byOwner = <String, List<TeamSession>>{};
  for (final TeamSession session in sessions) {
    byOwner.putIfAbsent(session.ownerId, () => <TeamSession>[]).add(session);
  }
  final List<DriverCardData> cards = <DriverCardData>[
    for (final MapEntry<String, List<TeamSession>> entry in byOwner.entries)
      _cardOf(entry.key, entry.value, since),
  ];
  return cards..sort((DriverCardData a, DriverCardData b) {
    if (a.trainingNow != b.trainingNow) {
      return a.trainingNow ? -1 : 1;
    }
    return (b.latest.startedAt ?? _never).compareTo(
      a.latest.startedAt ?? _never,
    );
  });
}

DriverCardData _cardOf(
  String ownerId,
  List<TeamSession> sessions,
  DateTime since,
) {
  TeamSession latest = sessions.first;
  for (final TeamSession session in sessions) {
    if ((session.startedAt ?? _never).isAfter(latest.startedAt ?? _never)) {
      latest = session;
    }
  }
  int? best;
  int weekLaps = 0;
  int weekSeconds = 0;
  for (final TeamSession session in sessions) {
    final int? sessionBest = session.bestMs;
    if (session.combo == latest.combo &&
        sessionBest != null &&
        (best == null || sessionBest < best)) {
      best = sessionBest;
    }
    final DateTime? startedAt = session.startedAt;
    if (startedAt != null && !startedAt.isBefore(since)) {
      weekLaps += session.laps;
      weekSeconds += session.drivingSeconds;
    }
  }
  return DriverCardData(
    ownerId: ownerId,
    latest: latest,
    bestMs: best,
    trainingNow: sessions.any((TeamSession session) => session.trainingNow),
    weekLaps: weekLaps,
    weekSeconds: weekSeconds,
  );
}

class LapSession {
  const LapSession({required this.sessionId, required this.laps});

  final String sessionId;

  /// Lap 1 first.
  final List<TeamLap> laps;

  TeamLap get first => laps.first;

  /// The fastest valid lap.
  TeamLap? get best {
    TeamLap? best;
    for (final TeamLap lap in laps) {
      if (lap.valid &&
          lap.lapMs > 0 &&
          (best == null || lap.lapMs < best.lapMs)) {
        best = lap;
      }
    }
    return best;
  }
}

/// Groups laps by session and keeps the order in which the sessions came.
List<LapSession> lapSessions(List<TeamLap> laps) {
  final Map<String, List<TeamLap>> bySession = <String, List<TeamLap>>{};
  for (final TeamLap lap in laps) {
    bySession.putIfAbsent(lap.sessionId, () => <TeamLap>[]).add(lap);
  }
  return <LapSession>[
    for (final MapEntry<String, List<TeamLap>> entry in bySession.entries)
      LapSession(
        sessionId: entry.key,
        laps: entry.value
          ..sort((TeamLap a, TeamLap b) => a.number.compareTo(b.number)),
      ),
  ];
}

/// The lap to compare with when the user has not picked one: the coach's
/// reference, else the best of the team. Never the lap itself.
BestLap? suggestedRival(String lapId, TeamCombo? combo) {
  for (final BestLap? candidate in <BestLap?>[combo?.reference, combo?.best]) {
    if (candidate != null && candidate.lapId != lapId) {
      return candidate;
    }
  }
  return null;
}
