import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fluxer_app/core/theme/fluxer_theme_extension.dart';
import 'package:fluxer_app/features/team/domain/team_models.dart';
import 'package:fluxer_app/features/team/presentation/lap_page.dart';
import 'package:fluxer_app/features/team/presentation/team_texts.dart';
import 'package:fluxer_app/features/team/presentation/widgets/team_widgets.dart';
import 'package:fluxer_app/features/team/providers/team_providers.dart';
import 'package:fluxer_app/features/ui/ui.dart';
import 'package:fluxer_app/material_ui.dart';
import 'package:fluxer_app/shared/icons/phosphor.dart';

/// The fastest lap of each driver on one track with one car.
class RecordsTab extends ConsumerStatefulWidget {
  const RecordsTab({required this.channelId, required this.guildId, super.key});

  final String channelId;
  final String? guildId;

  @override
  ConsumerState<RecordsTab> createState() => _RecordsTabState();
}

class _RecordsTabState extends ConsumerState<RecordsTab> {
  String? _comboKey;

  Future<void> _pickCombo(List<TeamCombo> combos) async {
    final TeamTexts texts = TeamTexts.of(context);
    final String? picked = await FluxerBottomSheet.showScrollable<String>(
      context,
      title: texts.trackAndCar,
      builder:
          (BuildContext context, ScrollController controller, VoidCallback _) =>
              ListView(
                controller: controller,
                padding: EdgeInsets.all(context.layout.pageGutter),
                children: <Widget>[
                  for (final TeamCombo combo in combos)
                    Padding(
                      padding: EdgeInsets.only(bottom: context.layout.s2),
                      child: TeamCard(
                        onTap: () => Navigator.of(context).pop(combo.key),
                        child: _ComboLabel(combo: combo),
                      ),
                    ),
                ],
              ),
    );
    if (picked != null && mounted) {
      setState(() => _comboKey = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final TeamTexts texts = TeamTexts.of(context);
    return TeamAsync<List<TeamCombo>>(
      value: ref.watch(teamCombosProvider(widget.channelId)),
      onRetry: () => ref.invalidate(teamCombosProvider(widget.channelId)),
      builder: (List<TeamCombo> combos) {
        if (combos.isEmpty) {
          return TeamMessage(
            icon: PhosphorIconsBold.trophy,
            title: texts.noLapsTitle,
            body: texts.noLapsBody,
          );
        }
        final TeamCombo combo = combos.firstWhere(
          (TeamCombo combo) => combo.key == _comboKey,
          orElse: () => combos.first,
        );
        final TeamComboKey key = (
          channelId: widget.channelId,
          comboKey: combo.key,
        );
        return TeamList(
          children: <Widget>[
            TeamCard(
              onTap: combos.length < 2
                  ? null
                  : () => unawaited(_pickCombo(combos)),
              child: Row(
                children: <Widget>[
                  Expanded(child: _ComboLabel(combo: combo)),
                  if (combos.length > 1)
                    Text(
                      texts.change,
                      style: context.textStyles.bodyMedium.copyWith(
                        color: context.colors.textLink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
              ),
            ),
            TeamAsync<TeamRecords>(
              value: ref.watch(teamRecordsProvider(key)),
              onRetry: () => ref.invalidate(teamRecordsProvider(key)),
              builder: (TeamRecords records) => _Records(
                records: records,
                channelId: widget.channelId,
                guildId: widget.guildId,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ComboLabel extends StatelessWidget {
  const _ComboLabel({required this.combo});

  final TeamCombo combo;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          combo.track ?? TeamTexts.unknown,
          style: context.textStyles.username,
        ),
        TeamHint(
          <String?>[
            combo.car,
            TeamTexts.of(context).count(combo.lapCount),
          ].nonNulls.join(' · '),
        ),
      ],
    );
  }
}

class _Records extends StatelessWidget {
  const _Records({
    required this.records,
    required this.channelId,
    required this.guildId,
  });

  final TeamRecords records;
  final String channelId;
  final String? guildId;

  void _open(BuildContext context, BestLap lap) => unawaited(
    Navigator.of(context).push(
      teamRoute(
        LapPage(channelId: channelId, guildId: guildId, lapId: lap.lapId),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final TeamTexts texts = TeamTexts.of(context);
    if (records.drivers.isEmpty) {
      return TeamHint(texts.noLapsBody);
    }
    final int fastest = records.drivers.first.best!.lapMs;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        TeamHint(records.onlySelf ? texts.onlyYou : texts.tapToAnalyse),
        SizedBox(height: context.layout.s2),
        TeamCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: <Widget>[
              for (final (int index, DriverRecord driver)
                  in records.drivers.indexed)
                _RecordRow(
                  position: records.onlySelf ? null : index + 1,
                  driver: driver,
                  gapMs: driver.best!.lapMs - fastest,
                  guildId: guildId,
                  onTap: () => _open(context, driver.best!),
                ),
            ],
          ),
        ),
        if (records.hasIdeal) ...<Widget>[
          SizedBox(height: context.layout.s3),
          _IdealLap(records: records, guildId: guildId),
        ],
      ],
    );
  }
}

class _RecordRow extends StatelessWidget {
  const _RecordRow({
    required this.position,
    required this.driver,
    required this.gapMs,
    required this.guildId,
    required this.onTap,
  });

  final int? position;
  final DriverRecord driver;
  final int gapMs;
  final String? guildId;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final TeamTexts texts = TeamTexts.of(context);
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: context.layout.s4,
            vertical: context.layout.s3,
          ),
          child: Row(
            children: <Widget>[
              if (position != null)
                SizedBox(
                  width: 28,
                  child: TeamTime(
                    '$position',
                    color: position == 1
                        ? context.colors.brandPrimary
                        : context.colors.textSecondary,
                  ),
                ),
              TeamDriverAvatar(
                userId: driver.ownerId,
                guildId: guildId,
                size: 36,
              ),
              SizedBox(width: context.layout.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    TeamDriverName(userId: driver.ownerId, guildId: guildId),
                    TeamHint(texts.day(driver.date, now: DateTime.now())),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  TeamTime(texts.lapTime(driver.best!.lapMs)),
                  if (gapMs > 0) TeamHint(texts.signedSeconds(gapMs / 1000)),
                ],
              ),
              SizedBox(width: context.layout.s1),
              PhosphorIcon(
                PhosphorIconsBold.caretRight,
                size: 16,
                color: context.colors.textPrimaryMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IdealLap extends StatelessWidget {
  const _IdealLap({required this.records, required this.guildId});

  final TeamRecords records;
  final String? guildId;

  @override
  Widget build(BuildContext context) {
    final TeamTexts texts = TeamTexts.of(context);
    return TeamCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(texts.idealTitle, style: context.textStyles.username),
                    TeamHint(texts.idealBody),
                  ],
                ),
              ),
              TeamTime(texts.lapTime(records.idealMs), large: true),
            ],
          ),
          SizedBox(height: context.layout.s2),
          for (final (int index, IdealSector sector)
              in records.idealSectors.indexed)
            Padding(
              padding: EdgeInsets.only(top: context.layout.s2),
              child: Row(
                children: <Widget>[
                  Expanded(child: TeamHint(texts.sector(index + 1))),
                  Expanded(
                    child: TeamDriverName(
                      userId: sector.ownerId,
                      guildId: guildId,
                      style: context.textStyles.bodySmall.copyWith(
                        color: context.colors.textPrimary,
                      ),
                    ),
                  ),
                  TeamTime(texts.lapTime(sector.ms)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
