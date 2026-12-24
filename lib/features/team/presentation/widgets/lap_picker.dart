import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fluxer_app/core/theme/fluxer_theme_extension.dart';
import 'package:fluxer_app/features/team/domain/team_models.dart';
import 'package:fluxer_app/features/team/presentation/team_texts.dart';
import 'package:fluxer_app/features/team/presentation/widgets/team_widgets.dart';
import 'package:fluxer_app/features/team/providers/team_providers.dart';
import 'package:fluxer_app/features/ui/ui.dart';
import 'package:fluxer_app/material_ui.dart';

/// Lets the user choose the lap to compare with, on the same track and car.
Future<BestLap?> showLapPicker(
  BuildContext context, {
  required TeamLap lap,
  required TeamCombo? combo,
  required String channelId,
  required String? guildId,
}) => FluxerBottomSheet.showScrollable<BestLap>(
  context,
  title: TeamTexts.of(context).chooseRival,
  builder:
      (BuildContext context, ScrollController controller, VoidCallback _) =>
          _LapPicker(
            lap: lap,
            combo: combo,
            channelId: channelId,
            guildId: guildId,
            controller: controller,
          ),
);

class _LapPicker extends ConsumerWidget {
  const _LapPicker({
    required this.lap,
    required this.combo,
    required this.channelId,
    required this.guildId,
    required this.controller,
  });

  final TeamLap lap;
  final TeamCombo? combo;
  final String channelId;
  final String? guildId;
  final ScrollController controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final TeamTexts texts = TeamTexts.of(context);
    final String? comboKey = lap.comboKey;
    final AsyncValue<TeamRecords>? records = comboKey == null
        ? null
        : ref.watch(
            teamRecordsProvider((channelId: channelId, comboKey: comboKey)),
          );
    // Without the key, laps from other tracks would come along.
    final AsyncValue<List<TeamLap>>? own = comboKey == null
        ? null
        : ref.watch(
            driverLapsProvider((
              channelId: channelId,
              ownerId: lap.ownerId,
              comboKey: comboKey,
            )),
          );
    final BestLap? reference = combo?.reference;
    final List<BestLap> bests = <BestLap>[
      for (final DriverRecord driver
          in records?.value?.drivers ?? const <DriverRecord>[])
        if (driver.best!.lapId != lap.lapId) driver.best!,
    ];
    final List<TeamLap> others = <TeamLap>[
      for (final TeamLap other in own?.value ?? const <TeamLap>[])
        if (other.lapId != lap.lapId &&
            other.valid &&
            other.lapMs > 0 &&
            other.hasTelemetry)
          other,
    ]..sort((TeamLap a, TeamLap b) => a.lapMs.compareTo(b.lapMs));
    final bool loading =
        (records?.isLoading ?? false) || (own?.isLoading ?? false);
    final bool hasReference =
        reference != null && reference.lapId != lap.lapId;
    return ListView(
      controller: controller,
      padding: EdgeInsets.fromLTRB(
        context.layout.pageGutter,
        0,
        context.layout.pageGutter,
        context.layout.s6,
      ),
      children: <Widget>[
        if (hasReference) ...<Widget>[
          TeamSectionTitle(texts.coachReference),
          _LapChoice(lap: reference, guildId: guildId),
        ],
        if (bests.isNotEmpty) ...<Widget>[
          TeamSectionTitle(texts.bestOfEach),
          for (final BestLap best in bests)
            _LapChoice(
              lap: best,
              guildId: guildId,
              note: best.lapId == combo?.best?.lapId ? texts.teamBest : null,
            ),
        ],
        if (others.isNotEmpty) ...<Widget>[
          TeamSectionTitle(texts.sameDriver),
          for (final TeamLap other in others.take(20))
            _LapChoice(
              lap: BestLap(
                lapId: other.lapId,
                ownerId: other.ownerId,
                lapMs: other.lapMs,
              ),
              guildId: guildId,
              note:
                  '${texts.lapNumber(other.number)} · '
                  '${texts.day(other.date, now: DateTime.now())}',
            ),
        ],
        if (loading)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: FluxerLoadingSpinner()),
          )
        else if (!hasReference && bests.isEmpty && others.isEmpty)
          TeamHint(
            (own?.hasError ?? false) || (records?.hasError ?? false)
                ? texts.loadFailed
                : texts.noOtherLaps,
          ),
      ],
    );
  }
}

class _LapChoice extends StatelessWidget {
  const _LapChoice({required this.lap, required this.guildId, this.note});

  final BestLap lap;
  final String? guildId;
  final String? note;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: InkWell(
        onTap: () => Navigator.of(context).pop(lap),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: context.layout.s2),
          child: Row(
            children: <Widget>[
              TeamDriverAvatar(userId: lap.ownerId, guildId: guildId, size: 36),
              SizedBox(width: context.layout.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    TeamDriverName(userId: lap.ownerId, guildId: guildId),
                    if (note != null) TeamHint(note!),
                  ],
                ),
              ),
              TeamTime(TeamTexts.of(context).lapTime(lap.lapMs)),
            ],
          ),
        ),
      ),
    );
  }
}
