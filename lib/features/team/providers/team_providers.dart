import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:fluxer_app/core/api/fluxer_client_provider.dart';
import 'package:fluxer_app/features/team/data/team_api.dart';
import 'package:fluxer_app/features/team/domain/lap_telemetry.dart';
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

/// Community id to the id of its team channel.
final FutureProvider<Map<String, String>> myTeamsProvider =
    FutureProvider<Map<String, String>>(
      (Ref ref) => ref.watch(teamApiProvider).myTeams(),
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
          ref.watch(teamApiProvider).sessions(channelId),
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
          !(ref.watch(myTeamsProvider).value?.containsKey(guildId) ?? true));
}
