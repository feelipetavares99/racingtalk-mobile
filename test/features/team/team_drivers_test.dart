import 'package:flutter_test/flutter_test.dart';
import 'package:fluxer_app/features/team/domain/team_drivers.dart';
import 'package:fluxer_app/features/team/domain/team_models.dart';

TeamSession _session(
  String ownerId,
  DateTime startedAt, {
  int? bestMs,
  String combo = 'a',
  bool trainingNow = false,
}) => TeamSession(
  sessionId: '$ownerId-$startedAt',
  ownerId: ownerId,
  laps: 10,
  drivingSeconds: 600,
  trainingNow: trainingNow,
  startedAt: startedAt,
  bestMs: bestMs,
  comboKey: combo,
);

void main() {
  // A Wednesday.
  final DateTime now = DateTime(2026, 12, 23, 12);

  test('whoever is training now comes first, then the most recent', () {
    final List<DriverCardData> cards = driverCards(<TeamSession>[
      _session('old', DateTime(2026, 12, 20)),
      _session('recent', DateTime(2026, 12, 23, 10)),
      _session('driving', DateTime(2026, 12, 22), trainingNow: true),
    ], now: now);
    expect(cards.map((DriverCardData card) => card.ownerId), <String>[
      'driving',
      'recent',
      'old',
    ]);
  });

  test('the best lap never comes from another track', () {
    final DriverCardData card = driverCards(<TeamSession>[
      _session('1', DateTime(2026, 12, 23), bestMs: 90000),
      _session('1', DateTime(2026, 12, 22), bestMs: 89000),
      _session('1', DateTime(2026, 12, 21), bestMs: 60000, combo: 'b'),
    ], now: now).single;
    expect(card.bestMs, 89000);
  });

  test('the week starts on Monday', () {
    final DriverCardData card = driverCards(<TeamSession>[
      _session('1', DateTime(2026, 12, 21, 0, 1)),
      _session('1', DateTime(2026, 12, 20, 23, 59)),
    ], now: now).single;
    expect(card.weekLaps, 10);
  });

  test('compares with the reference first and never with the lap itself', () {
    const BestLap reference = BestLap(lapId: 'r', ownerId: '1', lapMs: 1);
    const BestLap best = BestLap(lapId: 'b', ownerId: '2', lapMs: 2);
    const TeamCombo combo = TeamCombo(
      key: 'a',
      lapCount: 3,
      best: best,
      reference: reference,
    );
    expect(suggestedRival('x', combo), reference);
    expect(suggestedRival('r', combo), best);
    expect(
      suggestedRival('b', const TeamCombo(key: 'a', lapCount: 1, best: best)),
      isNull,
    );
    expect(suggestedRival('x', null), isNull);
  });
}
