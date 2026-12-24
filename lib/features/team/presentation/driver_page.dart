import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fluxer_app/core/talker.dart';
import 'package:fluxer_app/core/theme/fluxer_theme_extension.dart';
import 'package:fluxer_app/features/team/data/team_api.dart';
import 'package:fluxer_app/features/team/domain/team_drivers.dart';
import 'package:fluxer_app/features/team/domain/team_models.dart';
import 'package:fluxer_app/features/team/presentation/lap_page.dart';
import 'package:fluxer_app/features/team/presentation/team_texts.dart';
import 'package:fluxer_app/features/team/presentation/widgets/team_widgets.dart';
import 'package:fluxer_app/features/team/providers/team_providers.dart';
import 'package:fluxer_app/features/ui/ui.dart';
import 'package:fluxer_app/material_ui.dart';
import 'package:fluxer_app/shared/icons/phosphor.dart';

/// The sessions of one driver, newest first, with their laps.
class DriverPage extends ConsumerStatefulWidget {
  const DriverPage({
    required this.channelId,
    required this.guildId,
    required this.ownerId,
    super.key,
  });

  final String channelId;
  final String? guildId;
  final String ownerId;

  @override
  ConsumerState<DriverPage> createState() => _DriverPageState();
}

class _DriverPageState extends ConsumerState<DriverPage> {
  static const int _maxEmptyPages = 10;

  final List<TeamLap> _laps = <TeamLap>[];
  String? _nextBefore;
  bool _loading = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  void _loadMore() {
    setState(() {
      _loading = true;
      _failed = false;
    });
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final TeamApi api = ref.read(teamApiProvider);
      // In a busy team a page can come without laps of this driver.
      for (int page = 0; page < _maxEmptyPages; page++) {
        final TeamLapPage found = await api.laps(
          widget.channelId,
          ownerId: widget.ownerId,
          before: _nextBefore,
        );
        _laps.addAll(found.laps);
        _nextBefore = found.nextBefore;
        if (found.laps.isNotEmpty || _nextBefore == null) {
          break;
        }
      }
      if (mounted) {
        setState(() => _loading = false);
      }
    } on Exception catch (error, stack) {
      talker.handle(error, stack, '[Team] Could not load laps');
      if (mounted) {
        setState(() {
          _loading = false;
          _failed = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final TeamTexts texts = TeamTexts.of(context);
    final String? name = ref
        .watch(
          teamDriverProvider((
            userId: widget.ownerId,
            guildId: widget.guildId,
          )),
        )
        ?.displayName;
    return TeamPageFrame(
      title: name ?? texts.drivers,
      child: _buildBody(context, texts),
    );
  }

  Widget _buildBody(BuildContext context, TeamTexts texts) {
    if (_laps.isEmpty) {
      if (_loading) {
        return const Center(child: FluxerLoadingSpinner());
      }
      return _failed
          ? TeamLoadFailed(onRetry: _loadMore)
          : TeamMessage(
              icon: PhosphorIconsBold.steeringWheel,
              title: texts.noLapsTitle,
              body: texts.noLapsBody,
              action: _nextBefore == null
                  ? null
                  : FluxerButton.secondary(
                      label: texts.loadMore,
                      fitContent: true,
                      onPressed: _loadMore,
                    ),
            );
    }
    return TeamList(
      children: <Widget>[
        for (final LapSession session in lapSessions(_laps))
          _SessionCard(
            key: ValueKey<String>(session.sessionId),
            session: session,
            onOpen: (TeamLap lap) => unawaited(
              Navigator.of(context).push(
                teamRoute(
                  LapPage(
                    channelId: widget.channelId,
                    guildId: widget.guildId,
                    lapId: lap.lapId,
                  ),
                ),
              ),
            ),
          ),
        if (_failed) TeamHint(texts.loadFailed),
        if (_nextBefore != null || _failed)
          FluxerButton.secondary(
            label: _failed ? texts.retry : texts.loadMore,
            isLoading: _loading,
            onPressed: _loading ? null : _loadMore,
          ),
      ],
    );
  }
}

class _SessionCard extends StatefulWidget {
  const _SessionCard({required this.session, required this.onOpen, super.key});

  final LapSession session;
  final ValueChanged<TeamLap> onOpen;

  @override
  State<_SessionCard> createState() => _SessionCardState();
}

class _SessionCardState extends State<_SessionCard> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final TeamTexts texts = TeamTexts.of(context);
    final LapSession session = widget.session;
    final TeamLap first = session.first;
    final TeamLap? best = session.best;
    final String? conditions = texts.conditionsLine(first.conditions);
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
                    Text(
                      first.track ?? TeamTexts.unknown,
                      style: context.textStyles.username,
                    ),
                    if (first.car != null) TeamHint(first.car!),
                    TeamHint(
                      '${texts.day(first.date, now: DateTime.now())} · '
                      '${texts.sessionType(first.sessionType)}',
                    ),
                    if (conditions != null) TeamHint(conditions),
                  ],
                ),
              ),
              if (best != null)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: <Widget>[
                    TeamTime(texts.lapTime(best.lapMs), large: true),
                    TeamHint(texts.bestLap),
                  ],
                ),
            ],
          ),
          SizedBox(height: context.layout.s3),
          if (best != null) ...<Widget>[
            FluxerButton.primary(
              label: texts.analyseBest,
              onPressed: () => widget.onOpen(best),
            ),
            SizedBox(height: context.layout.s2),
          ],
          FluxerButton.secondary(
            label: _open ? texts.hideLaps : texts.showLaps(session.laps.length),
            onPressed: () => setState(() => _open = !_open),
          ),
          if (_open)
            for (final TeamLap lap in session.laps)
              _LapRow(
                lap: lap,
                isBest: lap.lapId == best?.lapId,
                onTap: () => widget.onOpen(lap),
              ),
        ],
      ),
    );
  }
}

class _LapRow extends StatelessWidget {
  const _LapRow({required this.lap, required this.isBest, required this.onTap});

  final TeamLap lap;
  final bool isBest;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final TeamTexts texts = TeamTexts.of(context);
    final String? note = isBest
        ? texts.bestLap
        : !lap.valid
        ? texts.invalid
        : !lap.hasTelemetry
        ? texts.timesOnly
        : null;
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: context.layout.touchTargetMin),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  texts.lapNumber(lap.number),
                  style: context.textStyles.bodyMedium.copyWith(
                    color: context.colors.textPrimary,
                  ),
                ),
              ),
              if (note != null) ...<Widget>[
                TeamHint(note),
                SizedBox(width: context.layout.s3),
              ],
              TeamTime(
                texts.lapTime(lap.lapMs),
                color: lap.valid ? null : context.colors.textSecondary,
              ),
              SizedBox(width: context.layout.s1),
              PhosphorIcon(
                PhosphorIconsBold.caretRight,
                size: 14,
                color: context.colors.textPrimaryMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
