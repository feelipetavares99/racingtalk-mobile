import 'package:fluxer_app/core/theme/fluxer_theme_extension.dart';
import 'package:fluxer_app/features/team/domain/lap_telemetry.dart';
import 'package:fluxer_app/features/team/domain/team_models.dart';
import 'package:fluxer_app/features/team/presentation/team_colors.dart';
import 'package:fluxer_app/features/team/presentation/team_texts.dart';
import 'package:fluxer_app/features/team/presentation/widgets/lap_chart.dart';
import 'package:fluxer_app/features/team/presentation/widgets/team_widgets.dart';
import 'package:fluxer_app/features/ui/ui.dart';
import 'package:fluxer_app/material_ui.dart';

/// The numbers of both laps, one row per measure.
class LapDataTab extends StatelessWidget {
  const LapDataTab({
    required this.lap,
    this.rival,
    this.telemetry,
    this.rivalTelemetry,
    super.key,
  });

  final TeamLap lap;
  final TeamLap? rival;
  final LapTelemetry? telemetry;
  final LapTelemetry? rivalTelemetry;

  @override
  Widget build(BuildContext context) {
    final TeamTexts texts = TeamTexts.of(context);
    final TeamLap? rival = this.rival;
    _DataRow row(
      String label,
      String Function(TeamLap lap, LapTelemetry? data) read,
    ) => _DataRow(
      label: label,
      value: read(lap, telemetry),
      rivalValue: rival == null ? null : read(rival, rivalTelemetry),
    );
    // Sectors compare only when both laps have the same ones.
    final int sectors =
        rival == null || rival.sectorsMs.length == lap.sectorsMs.length
        ? lap.sectorsMs.length
        : 0;
    return TeamList(
      children: <Widget>[
        _DataCard(
          hasRival: rival != null,
          rows: <Widget>[
            row(texts.lapTimeLabel, (TeamLap lap, _) => texts.lapTime(lap.lapMs)),
            for (int i = 0; i < sectors; i++)
              row(
                texts.sector(i + 1),
                (TeamLap lap, _) => texts.lapTime(lap.sectorsMs[i]),
              ),
            row(
              texts.topSpeed,
              (_, LapTelemetry? data) => texts.speedValue(data?.maxSpeed),
            ),
            row(
              texts.fuel,
              (TeamLap lap, LapTelemetry? data) =>
                  texts.litres(lap.fuelUsedL ?? data?.fuelUsedL),
            ),
            row(
              texts.abs,
              (_, LapTelemetry? data) => texts.secondsValue(data?.absSeconds),
            ),
          ],
        ),
        TeamSectionTitle(texts.conditionsTitle),
        _DataCard(
          hasRival: rival != null,
          rows: <Widget>[
            row(
              texts.trackTemp,
              (TeamLap lap, _) => texts.temperature(lap.conditions?.trackC),
            ),
            row(
              texts.airTemp,
              (TeamLap lap, _) => texts.temperature(lap.conditions?.airC),
            ),
            row(
              texts.humidity,
              (TeamLap lap, _) => texts.percent(lap.conditions?.humidityPct),
            ),
            row(
              texts.wind,
              (TeamLap lap, _) => texts.windSpeed(lap.conditions?.windMs),
            ),
            row(
              texts.sky,
              (TeamLap lap, _) => texts.skyName(lap.conditions?.sky),
            ),
          ],
        ),
        if (telemetry?.tyres.isNotEmpty ?? false) ...<Widget>[
          TeamSectionTitle(texts.tyresTitle),
          _DataCard(
            hasRival: rival != null,
            rows: <Widget>[
              for (final String wheel in telemetry!.tyres.keys)
                row(texts.tyre(wheel), (_, LapTelemetry? data) {
                  final TyreData? tyre = data?.tyres[wheel];
                  return '${texts.temperature(tyre?.temperatureC)}\n'
                      '${texts.pressure(tyre?.pressureKpa)}';
                }),
            ],
          ),
        ],
      ],
    );
  }
}

class _DataCard extends StatelessWidget {
  const _DataCard({required this.rows, required this.hasRival});

  final List<Widget> rows;
  final bool hasRival;

  @override
  Widget build(BuildContext context) {
    final TeamColors colors = TeamColors.of(context);
    return TeamCard(
      padding: EdgeInsets.symmetric(
        horizontal: context.layout.s3,
        vertical: context.layout.s2,
      ),
      child: Column(
        children: <Widget>[
          if (hasRival)
            Row(
              children: <Widget>[
                const Spacer(flex: 4),
                Expanded(
                  flex: 3,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: LapDot(color: colors.lap),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: LapDot(color: colors.rival),
                  ),
                ),
              ],
            ),
          ...rows,
        ],
      ),
    );
  }
}

class _DataRow extends StatelessWidget {
  const _DataRow({required this.label, required this.value, this.rivalValue});

  final String label;
  final String value;
  final String? rivalValue;

  @override
  Widget build(BuildContext context) {
    final TextStyle style = context.textStyles.bodySmall.copyWith(
      color: context.colors.textPrimary,
      fontWeight: FontWeight.w600,
      fontFeatures: kTabularFigures,
    );
    return Padding(
      padding: EdgeInsets.symmetric(vertical: context.layout.s2),
      child: Row(
        children: <Widget>[
          Expanded(flex: 4, child: TeamHint(label)),
          Expanded(
            flex: 3,
            child: Text(value, style: style, textAlign: TextAlign.end),
          ),
          if (rivalValue != null)
            Expanded(
              flex: 3,
              child: Text(rivalValue!, style: style, textAlign: TextAlign.end),
            ),
        ],
      ),
    );
  }
}
