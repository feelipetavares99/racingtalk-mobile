import 'package:fluxer_app/core/theme/fluxer_theme_extension.dart';
import 'package:fluxer_app/features/team/domain/lap_comparison.dart';
import 'package:fluxer_app/features/team/domain/lap_telemetry.dart';
import 'package:fluxer_app/features/team/presentation/team_colors.dart';
import 'package:fluxer_app/features/team/presentation/team_texts.dart';
import 'package:fluxer_app/features/team/presentation/widgets/lap_view_controller.dart';
import 'package:fluxer_app/features/team/presentation/widgets/team_widgets.dart';
import 'package:fluxer_app/features/team/presentation/widgets/track_map.dart';
import 'package:fluxer_app/features/ui/ui.dart';
import 'package:fluxer_app/material_ui.dart';
import 'package:fluxer_app/shared/icons/phosphor.dart';

/// Whether the zones can be called corners.
bool zonesAreCorners(LapComparison comparison) =>
    comparison.zones.length ==
    (comparison.other.officialCorners ?? comparison.lap.officialCorners);

/// The answer first: where the time went, in words and on the map.
class LapSummaryTab extends StatelessWidget {
  const LapSummaryTab({
    required this.lap,
    required this.comparison,
    required this.controller,
    required this.onZoneTap,
    this.notice,
    super.key,
  });

  final LapTelemetry lap;
  final LapComparison? comparison;
  final LapViewController controller;
  final ValueChanged<int> onZoneTap;
  final String? notice;

  @override
  Widget build(BuildContext context) {
    final TeamTexts texts = TeamTexts.of(context);
    final LapComparison? comparison = this.comparison;
    final List<ZoneDifference> losses =
        comparison?.biggestLosses(atLeast: kSameTimeSeconds) ??
        const <ZoneDifference>[];
    return TeamList(
      children: <Widget>[
        if (notice != null) TeamCard(child: TeamHint(notice!)),
        if (comparison != null) ...<Widget>[
          TeamSectionTitle(
            texts.whereTime,
            hint: losses.isEmpty ? texts.noLosses : texts.whereTimeHint,
          ),
          for (final ZoneDifference loss in losses)
            _LossCard(
              loss: loss,
              name: texts.zone(
                loss.zone.number,
                isCorner: zonesAreCorners(comparison),
              ),
              onTap: () => onZoneTap(loss.zone.number - 1),
            ),
        ],
        TeamSectionTitle(texts.trackMap),
        TrackMap(
          lap: lap,
          comparison: comparison,
          controller: controller,
          onZoneTap: onZoneTap,
          height: 260,
        ),
      ],
    );
  }
}

class _LossCard extends StatelessWidget {
  const _LossCard({
    required this.loss,
    required this.name,
    required this.onTap,
  });

  final ZoneDifference loss;
  final String name;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final TeamTexts texts = TeamTexts.of(context);
    return TeamCard(
      onTap: onTap,
      child: Row(
        children: <Widget>[
          Container(
            width: 4,
            height: 44,
            decoration: BoxDecoration(
              color: TeamColors.of(context).lost,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          SizedBox(width: context.layout.s3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(name, style: context.textStyles.username),
                TeamHint(texts.zoneDetails(loss)),
              ],
            ),
          ),
          SizedBox(width: context.layout.s2),
          TeamTime(texts.signedSeconds(loss.lostSeconds, digits: 2)),
          SizedBox(width: context.layout.s1),
          PhosphorIcon(
            PhosphorIconsBold.caretRight,
            size: 16,
            color: context.colors.textPrimaryMuted,
          ),
        ],
      ),
    );
  }
}
