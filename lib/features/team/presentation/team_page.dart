import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fluxer_app/core/providers/app/obscuring_overlay_tracker_provider.dart';
import 'package:fluxer_app/core/talker.dart';
import 'package:fluxer_app/core/theme/fluxer_theme_extension.dart';
import 'package:fluxer_app/features/team/domain/team_models.dart';
import 'package:fluxer_app/features/team/presentation/team_texts.dart';
import 'package:fluxer_app/features/team/presentation/widgets/drivers_tab.dart';
import 'package:fluxer_app/features/team/presentation/widgets/records_tab.dart';
import 'package:fluxer_app/features/team/presentation/widgets/team_widgets.dart';
import 'package:fluxer_app/features/team/providers/team_providers.dart';
import 'package:fluxer_app/features/ui/ui.dart';
import 'package:fluxer_app/material_ui.dart';
import 'package:fluxer_app/shared/icons/phosphor.dart';

Future<void> openTeamPage(
  BuildContext context, {
  required String channelId,
  required String? guildId,
}) async {
  final ProviderContainer container = ProviderScope.containerOf(
    context,
    listen: false,
  );
  container.read(obscuringOverlayTrackerProvider.notifier).push();
  try {
    await Navigator.of(context, rootNavigator: true).push(
      teamRoute(TeamPage(channelId: channelId, guildId: guildId)),
    );
  } finally {
    container
      ..invalidate(myTeamsProvider)
      ..read(obscuringOverlayTrackerProvider.notifier).pop();
  }
}

/// The team of a channel: who is driving and who is fastest.
class TeamPage extends ConsumerStatefulWidget {
  const TeamPage({
    required this.channelId,
    required this.guildId,
    this.initialTab = 0,
    super.key,
  });

  final String channelId;
  final String? guildId;
  final int initialTab;

  @override
  ConsumerState<TeamPage> createState() => _TeamPageState();
}

class _TeamPageState extends ConsumerState<TeamPage> {
  late int _tab = widget.initialTab;

  @override
  Widget build(BuildContext context) {
    final TeamTexts texts = TeamTexts.of(context);
    final String? guildId = widget.guildId;
    ref.listen(teamInfoProvider(widget.channelId), (_, next) {
      if (guildId != null && (next.value?.isOn ?? false)) {
        ref.read(seenTeamsProvider.notifier).add(guildId, widget.channelId);
      }
    });
    return TeamPageFrame(
      title: texts.team,
      child: TeamAsync<TeamInfo>(
        value: ref.watch(teamInfoProvider(widget.channelId)),
        onRetry: () => ref.invalidate(teamInfoProvider(widget.channelId)),
        builder: (TeamInfo info) => switch (info) {
          TeamInfo(isOn: true) => _buildTeam(context, texts),
          TeamInfo(canOffer: true) => _TurnOnTeam(
            channelId: widget.channelId,
            isNew: !info.exists,
          ),
          _ => TeamMessage(
            icon: PhosphorIconsBold.flagCheckered,
            title: texts.offTitle,
            body: texts.offBody,
          ),
        },
      ),
    );
  }

  Widget _buildTeam(BuildContext context, TeamTexts texts) {
    return Column(
      children: <Widget>[
        Padding(
          padding: EdgeInsets.only(bottom: context.layout.s2),
          child: FluxerSegmentedTabs(
            tabs: <FluxerTab>[
              FluxerTab(label: texts.drivers),
              FluxerTab(label: texts.records),
            ],
            selectedIndex: _tab,
            onChanged: (int index) => setState(() => _tab = index),
          ),
        ),
        Expanded(
          child: _tab == 0
              ? DriversTab(
                  channelId: widget.channelId,
                  guildId: widget.guildId,
                )
              : RecordsTab(
                  channelId: widget.channelId,
                  guildId: widget.guildId,
                ),
        ),
      ],
    );
  }
}

class _TurnOnTeam extends ConsumerStatefulWidget {
  const _TurnOnTeam({required this.channelId, required this.isNew});

  final bool isNew;

  final String channelId;

  @override
  ConsumerState<_TurnOnTeam> createState() => _TurnOnTeamState();
}

class _TurnOnTeamState extends ConsumerState<_TurnOnTeam> {
  bool _busy = false;
  bool _failed = false;

  Future<void> _turnOn() async {
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      await ref.read(teamApiProvider).turnOn(widget.channelId, isNew: widget.isNew);
      if (mounted) {
        ref.invalidate(teamInfoProvider(widget.channelId));
      }
    } on Exception catch (error, stack) {
      talker.handle(error, stack, '[Team] Could not turn on the team');
      if (mounted) {
        setState(() => _failed = true);
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final TeamTexts texts = TeamTexts.of(context);
    return TeamMessage(
      icon: PhosphorIconsBold.flagCheckered,
      title: texts.offerTitle,
      body: _failed ? texts.turnOnFailed : texts.offerBody,
      action: FluxerButton.primary(
        label: texts.turnOn,
        fitContent: true,
        isLoading: _busy,
        onPressed: _busy ? null : () => unawaited(_turnOn()),
      ),
    );
  }
}
