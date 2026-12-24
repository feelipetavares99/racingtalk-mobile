import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fluxer_app/core/theme/fluxer_theme_extension.dart';
import 'package:fluxer_app/features/team/domain/team_drivers.dart';
import 'package:fluxer_app/features/team/domain/team_models.dart';
import 'package:fluxer_app/features/team/presentation/driver_page.dart';
import 'package:fluxer_app/features/team/presentation/team_texts.dart';
import 'package:fluxer_app/features/team/presentation/widgets/team_widgets.dart';
import 'package:fluxer_app/features/team/providers/team_providers.dart';
import 'package:fluxer_app/features/ui/ui.dart';
import 'package:fluxer_app/material_ui.dart';
import 'package:fluxer_app/shared/icons/phosphor.dart';

class DriversTab extends ConsumerWidget {
  const DriversTab({required this.channelId, required this.guildId, super.key});

  final String channelId;
  final String? guildId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final TeamTexts texts = TeamTexts.of(context);
    final bool notSending =
        ref.watch(sendsLapsProvider(channelId)).value == false;
    return TeamAsync<List<TeamSession>>(
      value: ref.watch(teamSessionsProvider(channelId)),
      onRetry: () => ref.invalidate(teamSessionsProvider(channelId)),
      builder: (List<TeamSession> sessions) {
        final List<DriverCardData> cards = driverCards(
          sessions,
          now: DateTime.now(),
        );
        return RefreshIndicator(
          onRefresh: () =>
              ref.refresh(teamSessionsProvider(channelId).future),
          child: TeamList(
            children: <Widget>[
              if (notSending)
                TeamCard(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      PhosphorIcon(
                        PhosphorIconsBold.desktop,
                        size: 20,
                        color: context.colors.brandPrimary,
                      ),
                      SizedBox(width: context.layout.s3),
                      Expanded(child: TeamHint(texts.notSending)),
                    ],
                  ),
                ),
              if (cards.isEmpty)
                TeamMessage(
                  icon: PhosphorIconsBold.steeringWheel,
                  title: texts.noLapsTitle,
                  body: texts.noLapsBody,
                ),
              for (final DriverCardData card in cards)
                _DriverCard(card: card, channelId: channelId, guildId: guildId),
            ],
          ),
        );
      },
    );
  }
}

class _DriverCard extends StatelessWidget {
  const _DriverCard({
    required this.card,
    required this.channelId,
    required this.guildId,
  });

  final DriverCardData card;
  final String channelId;
  final String? guildId;

  @override
  Widget build(BuildContext context) {
    final TeamTexts texts = TeamTexts.of(context);
    final String? line = trackAndCarLine(card.latest.track, card.latest.car);
    return TeamCard(
      onTap: () => unawaited(
        Navigator.of(context).push(
          teamRoute(
            DriverPage(
              channelId: channelId,
              guildId: guildId,
              ownerId: card.ownerId,
            ),
          ),
        ),
      ),
      child: Row(
        children: <Widget>[
          TeamDriverAvatar(userId: card.ownerId, guildId: guildId),
          SizedBox(width: context.layout.s3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                TeamDriverName(userId: card.ownerId, guildId: guildId),
                if (card.trainingNow)
                  Row(
                    children: <Widget>[
                      PhosphorIcon(
                        PhosphorIconsFill.circle,
                        size: 8,
                        color: context.colors.statusOnline,
                      ),
                      SizedBox(width: context.layout.s1),
                      Flexible(
                        child: Text(
                          texts.trainingNow,
                          style: context.textStyles.bodySmall.copyWith(
                            color: context.colors.textPrimary,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                if (line != null) TeamHint(line),
                TeamHint(texts.week(card.weekLaps, card.weekSeconds)),
              ],
            ),
          ),
          SizedBox(width: context.layout.s2),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              TeamTime(texts.lapTime(card.bestMs)),
              TeamHint(texts.bestLap),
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
    );
  }
}
