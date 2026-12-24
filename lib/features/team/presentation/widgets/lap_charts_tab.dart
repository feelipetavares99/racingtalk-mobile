import 'dart:typed_data';

import 'package:fluxer_app/core/theme/fluxer_theme_extension.dart';
import 'package:fluxer_app/features/team/domain/lap_comparison.dart';
import 'package:fluxer_app/features/team/domain/lap_telemetry.dart';
import 'package:fluxer_app/features/team/presentation/team_colors.dart';
import 'package:fluxer_app/features/team/presentation/team_texts.dart';
import 'package:fluxer_app/features/team/presentation/widgets/lap_chart.dart';
import 'package:fluxer_app/features/team/presentation/widgets/lap_summary_tab.dart';
import 'package:fluxer_app/features/team/presentation/widgets/lap_view_controller.dart';
import 'package:fluxer_app/features/team/presentation/widgets/team_widgets.dart';
import 'package:fluxer_app/features/team/presentation/widgets/track_map.dart';
import 'package:fluxer_app/features/ui/ui.dart';
import 'package:fluxer_app/material_ui.dart';

/// The curves of both laps, one under the other, with a small map on top.
class LapChartsTab extends StatefulWidget {
  const LapChartsTab({
    required this.lap,
    required this.comparison,
    required this.controller,
    this.notice,
    super.key,
  });

  final LapTelemetry lap;
  final LapComparison? comparison;
  final LapViewController controller;
  final String? notice;

  @override
  State<LapChartsTab> createState() => _LapChartsTabState();
}

class _LapChartsTabState extends State<LapChartsTab> {
  bool _more = false;

  @override
  Widget build(BuildContext context) {
    final TeamTexts texts = TeamTexts.of(context);
    final TeamColors colors = TeamColors.of(context);
    final LapComparison? comparison = widget.comparison;
    final LapTelemetry? rival = comparison?.other;
    List<LapSeries> both(Float64List Function(LapTelemetry lap) channel) =>
        <LapSeries>[
          if (rival != null) (values: channel(rival), color: colors.rival),
          (values: channel(widget.lap), color: colors.lap),
        ];
    String percent(double value) => '${(value * 100).round()}%';
    return Column(
      children: <Widget>[
        if (comparison != null)
          _ZonePicker(comparison: comparison, controller: widget.controller),
        Expanded(
          child: TeamList(
            children: <Widget>[
              if (widget.notice != null)
                TeamCard(child: TeamHint(widget.notice!)),
              TrackMap(
                lap: widget.lap,
                comparison: comparison,
                controller: widget.controller,
                onZoneTap: comparison == null
                    ? null
                    : (int index) =>
                          _showZone(widget.controller, comparison, index),
                height: 150,
              ),
              TeamHint(texts.chartsHint),
              LapChart(
                title: texts.speed,
                series: both((LapTelemetry lap) => lap.speed),
                controller: widget.controller,
                format: texts.speedValue,
                height: 160,
              ),
              if (comparison != null)
                LapChart(
                  title: texts.gap,
                  hint: texts.gapHint,
                  series: <LapSeries>[
                    (
                      values: comparison.delta,
                      color: context.colors.textPrimary,
                    ),
                  ],
                  controller: widget.controller,
                  format: texts.signedSeconds,
                  isGap: true,
                ),
              LapChart(
                title: texts.brake,
                series: both((LapTelemetry lap) => lap.brake),
                controller: widget.controller,
                format: percent,
                range: const (-0.03, 1.03),
                height: 90,
              ),
              LapChart(
                title: texts.throttle,
                series: both((LapTelemetry lap) => lap.throttle),
                controller: widget.controller,
                format: percent,
                range: const (-0.03, 1.03),
                height: 90,
              ),
              if (_more) ...<Widget>[
                LapChart(
                  title: texts.gear,
                  series: both((LapTelemetry lap) => lap.gear),
                  controller: widget.controller,
                  format: (double value) => '${value.round()}',
                  stepped: true,
                  height: 90,
                ),
                LapChart(
                  title: texts.steering,
                  series: both((LapTelemetry lap) => lap.steering),
                  controller: widget.controller,
                  format: (double value) => '${value.round()}°',
                  height: 110,
                ),
              ],
              FluxerButton.secondary(
                label: _more ? texts.lessCharts : texts.moreCharts,
                onPressed: () => setState(() => _more = !_more),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

void _showZone(
  LapViewController controller,
  LapComparison comparison,
  int index,
) {
  final TrackZone zone = comparison.zones[index].zone;
  controller.showZone(index, zone.start, zone.end);
}

/// "Whole lap" and one button per zone, always in reach above the charts.
class _ZonePicker extends StatelessWidget {
  const _ZonePicker({required this.comparison, required this.controller});

  final LapComparison comparison;
  final LapViewController controller;

  @override
  Widget build(BuildContext context) {
    final TeamTexts texts = TeamTexts.of(context);
    final bool corners = zonesAreCorners(comparison);
    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext context, Widget? _) => SizedBox(
        height: 52,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: context.layout.pageGutter),
          children: <Widget>[
            _ZoneButton(
              label: texts.wholeLap,
              selected: controller.start == 0 && controller.end == 1,
              onTap: controller.showAll,
            ),
            for (final (int index, ZoneDifference zone)
                in comparison.zones.indexed)
              _ZoneButton(
                label: texts.zone(zone.zone.number, isCorner: corners),
                selected: controller.zone == index,
                onTap: () => _showZone(controller, comparison, index),
              ),
          ],
        ),
      ),
    );
  }
}

class _ZoneButton extends StatelessWidget {
  const _ZoneButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8, top: 4, bottom: 4),
      child: Semantics(
        button: true,
        selected: selected,
        child: Material(
          color: selected
              ? context.colors.brandPrimaryFill
              : context.colors.backgroundTertiary,
          borderRadius: context.layout.radiusLg,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Center(
                child: Text(
                  label,
                  style: context.textStyles.bodySmall.copyWith(
                    color: selected
                        ? context.colors.textOnBrandPrimary
                        : context.colors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
