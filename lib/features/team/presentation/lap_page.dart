import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fluxer_app/core/theme/fluxer_theme_extension.dart';
import 'package:fluxer_app/features/team/domain/lap_comparison.dart';
import 'package:fluxer_app/features/team/domain/lap_telemetry.dart';
import 'package:fluxer_app/features/team/domain/team_drivers.dart';
import 'package:fluxer_app/features/team/domain/team_models.dart';
import 'package:fluxer_app/features/team/presentation/team_colors.dart';
import 'package:fluxer_app/features/team/presentation/team_texts.dart';
import 'package:fluxer_app/features/team/presentation/widgets/lap_chart.dart';
import 'package:fluxer_app/features/team/presentation/widgets/lap_charts_tab.dart';
import 'package:fluxer_app/features/team/presentation/widgets/lap_data_tab.dart';
import 'package:fluxer_app/features/team/presentation/widgets/lap_picker.dart';
import 'package:fluxer_app/features/team/presentation/widgets/lap_summary_tab.dart';
import 'package:fluxer_app/features/team/presentation/widgets/lap_view_controller.dart';
import 'package:fluxer_app/features/team/presentation/widgets/team_widgets.dart';
import 'package:fluxer_app/features/team/providers/team_providers.dart';
import 'package:fluxer_app/features/ui/ui.dart';
import 'package:fluxer_app/material_ui.dart';
import 'package:fluxer_app/shared/icons/phosphor.dart';

enum LapTab { summary, charts, data }

/// One lap, compared from the start with the lap that matters most: the
/// coach's reference or the best of the team.
class LapPage extends ConsumerStatefulWidget {
  const LapPage({
    required this.channelId,
    required this.guildId,
    required this.lapId,
    this.initialTab = LapTab.summary,
    super.key,
  });

  final String channelId;
  final String? guildId;
  final String lapId;
  final LapTab initialTab;

  @override
  ConsumerState<LapPage> createState() => _LapPageState();
}

class _LapPageState extends ConsumerState<LapPage> {
  final LapViewController _view = LapViewController();
  late LapTab _tab = widget.initialTab;
  BestLap? _picked;
  LapComparison? _comparison;

  @override
  void dispose() {
    _view.dispose();
    super.dispose();
  }

  TeamLapKey _key(String lapId) => (channelId: widget.channelId, lapId: lapId);

  LapComparison _compare(LapTelemetry lap, LapTelemetry rival) {
    final LapComparison? current = _comparison;
    if (current != null &&
        identical(current.lap, lap) &&
        identical(current.other, rival)) {
      return current;
    }
    return _comparison = LapComparison(lap, rival);
  }

  Future<void> _pickRival(TeamLap lap, TeamCombo? combo) async {
    final BestLap? picked = await showLapPicker(
      context,
      lap: lap,
      combo: combo,
      channelId: widget.channelId,
      guildId: widget.guildId,
    );
    if (picked != null && mounted) {
      _view.showAll();
      setState(() => _picked = picked);
    }
  }

  void _openZone(LapComparison comparison, int index) {
    final TrackZone zone = comparison.zones[index].zone;
    _view.showZone(index, zone.start, zone.end);
    setState(() => _tab = LapTab.charts);
  }

  @override
  Widget build(BuildContext context) {
    final TeamTexts texts = TeamTexts.of(context);
    final AsyncValue<TeamLap> lap = ref.watch(
      teamLapProvider(_key(widget.lapId)),
    );
    return TeamPageFrame(
      title: texts.analysis,
      subtitle: trackAndCarLine(lap.value?.track, lap.value?.car),
      child: TeamAsync<TeamLap>(
        value: lap,
        onRetry: () => ref.invalidate(teamLapProvider(_key(widget.lapId))),
        builder: (TeamLap lap) => _buildLap(context, texts, lap),
      ),
    );
  }

  Widget _buildLap(BuildContext context, TeamTexts texts, TeamLap lap) {
    final AsyncValue<List<TeamCombo>> combos = ref.watch(
      teamCombosProvider(widget.channelId),
    );
    final TeamCombo? combo = combos.value
        ?.where((TeamCombo combo) => combo.key == lap.comboKey)
        .firstOrNull;
    final BestLap? rival = _picked ?? suggestedRival(lap.lapId, combo);
    final TeamLap? rivalLap = rival == null
        ? null
        : ref.watch(teamLapProvider(_key(rival.lapId))).value;
    return Column(
      children: <Widget>[
        Padding(
          padding: EdgeInsets.symmetric(horizontal: context.layout.pageGutter),
          child: _CompareHeader(
            lap: lap,
            rival: rival,
            guildId: widget.guildId,
            compact: _tab == LapTab.charts,
            loading: combos.isLoading && !combos.hasValue,
            onPick: () => unawaited(_pickRival(lap, combo)),
          ),
        ),
        SizedBox(height: context.layout.s3),
        TeamTabs(
          labels: <String>[texts.summary, texts.charts, texts.data],
          selectedIndex: _tab.index,
          onChanged: (int index) => setState(() => _tab = LapTab.values[index]),
        ),
        SizedBox(height: context.layout.s1),
        Expanded(child: _buildTab(texts, lap, rival, rivalLap)),
      ],
    );
  }

  Widget _buildTab(
    TeamTexts texts,
    TeamLap lap,
    BestLap? rival,
    TeamLap? rivalLap,
  ) {
    if (!lap.hasTelemetry) {
      return _tab == LapTab.data
          ? LapDataTab(lap: lap, rival: rivalLap)
          : TeamMessage(
              icon: PhosphorIconsBold.chartLine,
              title: texts.noTelemetry,
            );
    }
    final TeamLapKey key = _key(lap.lapId);
    final AsyncValue<LapTelemetry> telemetry = ref.watch(
      lapTelemetryProvider(key),
    );
    final AsyncValue<LapTelemetry>? rivalTelemetry =
        rival == null || rivalLap?.hasTelemetry == false
        ? null
        : ref.watch(lapTelemetryProvider(_key(rival.lapId)));
    if (_tab == LapTab.data) {
      return LapDataTab(
        lap: lap,
        rival: rivalLap,
        telemetry: telemetry.value,
        rivalTelemetry: rivalTelemetry?.value,
      );
    }
    return TeamAsync<LapTelemetry>(
      value: telemetry,
      onRetry: () => ref.invalidate(lapTelemetryProvider(key)),
      builder: (LapTelemetry data) {
        if (rivalTelemetry != null &&
            rivalTelemetry.isLoading &&
            !rivalTelemetry.hasValue) {
          return const Center(child: FluxerLoadingSpinner());
        }
        final LapTelemetry? rivalData = rivalTelemetry?.value;
        final LapComparison? comparison = rivalData == null
            ? null
            : _compare(data, rivalData);
        final String? notice = comparison != null
            ? null
            : rival == null
            ? texts.noRival
            : rivalTelemetry == null
            ? texts.rivalNoTelemetry
            : texts.rivalFailed;
        final VoidCallback? onRetry = rivalTelemetry?.hasError ?? false
            ? () => ref.invalidate(lapTelemetryProvider(_key(rival!.lapId)))
            : null;
        return _tab == LapTab.summary
            ? LapSummaryTab(
                lap: data,
                comparison: comparison,
                controller: _view,
                notice: notice,
                onRetry: onRetry,
                onZoneTap: (int index) => _openZone(comparison!, index),
              )
            : LapChartsTab(
                lap: data,
                comparison: comparison,
                controller: _view,
                notice: notice,
                onRetry: onRetry,
              );
      },
    );
  }
}

class _CompareHeader extends StatelessWidget {
  const _CompareHeader({
    required this.lap,
    required this.rival,
    required this.guildId,
    required this.compact,
    required this.loading,
    required this.onPick,
  });

  final TeamLap lap;
  final BestLap? rival;
  final String? guildId;

  /// Leaves the screen to the charts.
  final bool compact;
  final bool loading;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final TeamTexts texts = TeamTexts.of(context);
    final TeamColors colors = TeamColors.of(context);
    final BestLap? rival = this.rival;
    if (compact && rival != null) {
      return TeamCard(
        onTap: onPick,
        padding: EdgeInsets.symmetric(
          horizontal: context.layout.s3,
          vertical: context.layout.s2,
        ),
        child: Row(
          children: <Widget>[
            Expanded(
              child: _CompactLap(
                color: colors.lap,
                ownerId: lap.ownerId,
                guildId: guildId,
                lapMs: lap.lapMs,
              ),
            ),
            Expanded(
              child: _CompactLap(
                color: colors.rival,
                ownerId: rival.ownerId,
                guildId: guildId,
                lapMs: rival.lapMs,
              ),
            ),
          ],
        ),
      );
    }
    return TeamCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (rival != null) ...<Widget>[
            Semantics(
              liveRegion: true,
              child: TeamTime(
                texts.gapHeadline((lap.lapMs - rival.lapMs) / 1000),
                large: true,
              ),
            ),
            SizedBox(height: context.layout.s2),
          ],
          _LapLine(
            color: colors.lap,
            ownerId: lap.ownerId,
            guildId: guildId,
            lapMs: lap.lapMs,
            note: texts.lapNumber(lap.number),
          ),
          SizedBox(height: context.layout.s2),
          if (rival != null)
            Semantics(
              button: true,
              child: InkWell(
                onTap: onPick,
                child: _LapLine(
                  color: colors.rival,
                  ownerId: rival.ownerId,
                  guildId: guildId,
                  lapMs: rival.lapMs,
                  note: texts.change,
                  noteColor: context.colors.textLink,
                ),
              ),
            )
          else if (!loading)
            FluxerButton.secondary(label: texts.compare, onPressed: onPick),
        ],
      ),
    );
  }
}

class _CompactLap extends StatelessWidget {
  const _CompactLap({
    required this.color,
    required this.ownerId,
    required this.guildId,
    required this.lapMs,
  });

  final Color color;
  final String ownerId;
  final String? guildId;
  final int lapMs;

  @override
  Widget build(BuildContext context) => Row(
    children: <Widget>[
      LapDot(color: color, size: 12),
      SizedBox(width: context.layout.s2),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            TeamDriverName(
              userId: ownerId,
              guildId: guildId,
              style: context.textStyles.bodySmall,
            ),
            TeamTime(TeamTexts.of(context).lapTime(lapMs)),
          ],
        ),
      ),
    ],
  );
}

class _LapLine extends StatelessWidget {
  const _LapLine({
    required this.color,
    required this.ownerId,
    required this.guildId,
    required this.lapMs,
    required this.note,
    this.noteColor,
  });

  final Color color;
  final String ownerId;
  final String? guildId;
  final int lapMs;
  final String note;
  final Color? noteColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        LapDot(color: color, size: 12),
        SizedBox(width: context.layout.s2),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              TeamDriverName(userId: ownerId, guildId: guildId),
              Text(
                note,
                style: context.textStyles.bodySmall.copyWith(
                  color: noteColor ?? context.colors.textSecondary,
                  fontWeight: noteColor == null ? null : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        TeamTime(TeamTexts.of(context).lapTime(lapMs)),
      ],
    );
  }
}
