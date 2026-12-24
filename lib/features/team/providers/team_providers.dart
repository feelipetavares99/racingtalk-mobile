import 'package:dio/dio.dart' show DioException;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:fluxer_app/core/api/fluxer_client_provider.dart';
import 'package:fluxer_app/core/database/fluxer_database.dart' as db;
import 'package:fluxer_app/core/providers/database_provider.dart';
import 'package:fluxer_app/core/router/fluxer_router.dart';
import 'package:fluxer_app/features/channels/domain/channel.dart';
import 'package:fluxer_app/features/team/data/team_api.dart';
import 'package:fluxer_app/features/team/domain/lap_telemetry.dart';
import 'package:fluxer_app/features/team/domain/team_drivers.dart';
import 'package:fluxer_app/features/team/domain/team_models.dart';
import 'package:fluxer_app/shared/providers/guild_user_display_provider.dart';
import 'package:fluxer_app/shared/utils/guild_user_display.dart';

/// The user retries with a button; an answer such as "no access" never changes
/// by asking again.
Duration? _noRetry(int retryCount, Object error) => null;

final Provider<TeamApi> teamApiProvider = Provider<TeamApi>(
  (Ref ref) => DioTeamApi(ref.watch(fluxerDioProvider)),
  dependencies: const <ProviderOrFamily>[],
);

/// Lets a part of the app show the team screens with another source of laps.
final List<ProviderOrFamily> _teamApi = <ProviderOrFamily>[teamApiProvider];

/// Keeps trying while there is no connection; any answer is final.
Duration? _retryOffline(int retryCount, Object error) =>
    error is DioException && error.response == null && retryCount < 6
    ? Duration(seconds: 5 << retryCount)
    : null;

/// Community id to its team channel, for the teams the user drives in.
final FutureProvider<Map<String, String>> myTeamsProvider =
    FutureProvider<Map<String, String>>(
      (Ref ref) {
        // Another account has other teams.
        ref.watch(currentUserIdProvider);
        return ref.watch(teamApiProvider).myTeams();
      },
      dependencies: _teamApi,
      retry: _retryOffline,
    );

/// Teams found by opening them, for who follows a team without driving in it.
class SeenTeams extends Notifier<Map<String, String>> {
  @override
  Map<String, String> build() {
    ref.watch(currentUserIdProvider);
    return const <String, String>{};
  }

  void add(String guildId, String channelId) =>
      state = <String, String>{...state, guildId: channelId};
}

final NotifierProvider<SeenTeams, Map<String, String>> seenTeamsProvider =
    NotifierProvider<SeenTeams, Map<String, String>>(SeenTeams.new);

/// The team channel to offer as a shortcut in a community.
String? watchTeamChannel(WidgetRef ref, String guildId) =>
    ref.watch(seenTeamsProvider.select((teams) => teams[guildId])) ??
    ref.watch(myTeamsProvider.select((teams) => teams.value?[guildId]));

/// Whether any text channel of the community is already a team. The server has
/// no list of them, so this asks channel by channel; only who may create a
/// team needs it.
final FutureProviderFamily<bool, String> _guildHasTeamProvider = FutureProvider
    .autoDispose
    .family<bool, String>(
      (Ref ref, String guildId) async {
        ref.watch(currentUserIdProvider);
        final TeamApi api = ref.watch(teamApiProvider);
        final List<db.Channel> channels = await ref
            .watch(fluxerDatabaseProvider)
            .channelDao
            .getChannels(guildId);
        for (final db.Channel channel in channels) {
          if (channel.type == ChannelType.guildText.wireValue &&
              (await api.info(channel.id)).enabled) {
            return true;
          }
        }
        ref.keepAlive();
        return false;
      },
      dependencies: _teamApi,
      retry: _noRetry,
    );

final FutureProviderFamily<TeamInfo, String> teamInfoProvider = FutureProvider
    .autoDispose
    .family<TeamInfo, String>(
      (Ref ref, String channelId) => ref.watch(teamApiProvider).info(channelId),
      dependencies: _teamApi,
      retry: _noRetry,
    );

final FutureProviderFamily<bool, String> sendsLapsProvider = FutureProvider
    .autoDispose
    .family<bool, String>(
      (Ref ref, String channelId) =>
          ref.watch(teamApiProvider).sendsLaps(channelId),
      dependencies: _teamApi,
      retry: _noRetry,
    );

final FutureProviderFamily<List<TeamSession>, String> teamSessionsProvider =
    FutureProvider.autoDispose.family<List<TeamSession>, String>(
      (Ref ref, String channelId) =>
          ref
          .watch(teamApiProvider)
          .sessions(channelId, since: weekStart(DateTime.now())),
      dependencies: _teamApi,
      retry: _noRetry,
    );

final FutureProviderFamily<List<TeamCombo>, String> teamCombosProvider =
    FutureProvider.autoDispose.family<List<TeamCombo>, String>(
      (Ref ref, String channelId) =>
          ref.watch(teamApiProvider).combos(channelId),
      dependencies: _teamApi,
      retry: _noRetry,
    );

typedef TeamComboKey = ({String channelId, String comboKey});

final FutureProviderFamily<TeamRecords, TeamComboKey> teamRecordsProvider =
    FutureProvider.autoDispose.family<TeamRecords, TeamComboKey>(
      (Ref ref, TeamComboKey key) =>
          ref.watch(teamApiProvider).records(key.channelId, key.comboKey),
      dependencies: _teamApi,
      retry: _noRetry,
    );

typedef TeamLapKey = ({String channelId, String lapId});

final FutureProviderFamily<TeamLap, TeamLapKey> teamLapProvider = FutureProvider
    .autoDispose
    .family<TeamLap, TeamLapKey>(
      (Ref ref, TeamLapKey key) =>
          ref.watch(teamApiProvider).lap(key.channelId, key.lapId),
      dependencies: _teamApi,
      retry: _noRetry,
    );

final FutureProviderFamily<LapTelemetry, TeamLapKey> lapTelemetryProvider =
    FutureProvider.autoDispose.family<LapTelemetry, TeamLapKey>(
      (Ref ref, TeamLapKey key) =>
          ref.watch(teamApiProvider).telemetry(key.channelId, key.lapId),
      dependencies: _teamApi,
      retry: _noRetry,
    );

typedef DriverLapsKey = ({String channelId, String ownerId, String? comboKey});

/// The newest laps of one driver on one track with one car.
final FutureProviderFamily<List<TeamLap>, DriverLapsKey> driverLapsProvider =
    FutureProvider.autoDispose.family<List<TeamLap>, DriverLapsKey>(
      (Ref ref, DriverLapsKey key) async {
        final TeamLapPage page = await ref
            .watch(teamApiProvider)
            .laps(key.channelId, ownerId: key.ownerId, comboKey: key.comboKey);
        return page.laps;
      },
      dependencies: _teamApi,
      retry: _noRetry,
    );

typedef TeamDriverKey = ({String userId, String? guildId});

/// Name and photo of a driver, null until known.
final ProviderFamily<GuildUserDisplay?, TeamDriverKey> teamDriverProvider =
    Provider.autoDispose.family<GuildUserDisplay?, TeamDriverKey>(
      (Ref ref, TeamDriverKey key) => ref
          .watch(guildUserDisplayProvider((key.userId, key.guildId)))
          .value,
      dependencies: const <ProviderOrFamily>[],
    );

/// Whether a text channel shows the team button: the channel is a team, or the
/// user may turn it into the first team of the community.
bool watchShowsTeamButton(WidgetRef ref, String channelId, String guildId) {
  final TeamInfo? info = ref.watch(teamInfoProvider(channelId)).value;
  if (info == null) {
    return false;
  }
  return info.isOn ||
      (info.canOffer &&
          watchTeamChannel(ref, guildId) == null &&
          ref.watch(_guildHasTeamProvider(guildId)).value == false);
}
