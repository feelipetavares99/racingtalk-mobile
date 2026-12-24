import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:fluxer_app/features/team/domain/lap_telemetry.dart';
import 'package:fluxer_app/features/team/domain/team_models.dart';

abstract interface class TeamApi {
  /// The channel that is a team, for each community where the user has one.
  Future<Map<String, String>> myTeams();

  Future<TeamInfo> info(String channelId);

  /// Whether the user agreed, on the PC, to send their laps to this team.
  Future<bool> sendsLaps(String channelId);

  Future<void> turnOn(String channelId);

  Future<List<TeamSession>> sessions(String channelId);

  Future<TeamLapPage> laps(
    String channelId, {
    required String ownerId,
    String? comboKey,
    String? before,
  });

  Future<TeamLap> lap(String channelId, String lapId);

  Future<List<TeamCombo>> combos(String channelId);

  Future<TeamRecords> records(String channelId, String comboKey);

  Future<LapTelemetry> telemetry(String channelId, String lapId);
}

class DioTeamApi implements TeamApi {
  const DioTeamApi(this._dio);

  final Dio _dio;

  String _path(String channelId, String rest) =>
      '/channels/$channelId/racing/$rest';

  Future<Json> _get(String path, {Map<String, dynamic>? query}) async {
    final Response<Json> response = await _dio.get<Json>(
      path,
      queryParameters: query,
    );
    return response.data ?? const <String, dynamic>{};
  }

  @override
  Future<Map<String, String>> myTeams() async {
    final Json json = await _get('/users/@me/racing/settings');
    if (json['feature_enabled'] != true) {
      return const <String, String>{};
    }
    return <String, String>{
      for (final Json base in jsonObjects(json['bases']))
        base['guild_id'] as String: base['base_id'] as String,
    };
  }

  @override
  Future<TeamInfo> info(String channelId) async =>
      TeamInfo.fromJson(await _get(_path(channelId, 'base')));

  @override
  Future<bool> sendsLaps(String channelId) async =>
      (await _get(_path(channelId, 'me')))['opted_in'] == true;

  @override
  Future<void> turnOn(String channelId) => _dio.put<void>(
    _path(channelId, 'base'),
    data: const <String, dynamic>{'enabled': true, 'mode': 'equipe'},
  );

  @override
  Future<List<TeamSession>> sessions(String channelId) async {
    final Json json = await _get(_path(channelId, 'sessions'));
    return jsonObjects(json['sessions']).map(TeamSession.fromJson).toList();
  }

  @override
  Future<TeamLapPage> laps(
    String channelId, {
    required String ownerId,
    String? comboKey,
    String? before,
  }) async {
    final Json json = await _get(
      _path(channelId, 'feed'),
      query: <String, dynamic>{
        'owner_id': ownerId,
        'limit': 100,
        'combo': ?comboKey,
        'before': ?before,
      },
    );
    return TeamLapPage(
      laps: jsonObjects(json['laps']).map(TeamLap.fromJson).toList(),
      nextBefore: json['next_before'] as String?,
    );
  }

  @override
  Future<TeamLap> lap(String channelId, String lapId) async =>
      TeamLap.fromJson(await _get(_path(channelId, 'laps/$lapId')));

  @override
  Future<List<TeamCombo>> combos(String channelId) async {
    final Json json = await _get(_path(channelId, 'combos'));
    final DateTime never = DateTime.fromMillisecondsSinceEpoch(0);
    return jsonObjects(json['combos']).map(TeamCombo.fromJson).toList()..sort(
      (TeamCombo a, TeamCombo b) =>
          (b.lastDrivenAt ?? never).compareTo(a.lastDrivenAt ?? never),
    );
  }

  @override
  Future<TeamRecords> records(String channelId, String comboKey) async =>
      TeamRecords.fromJson(
        await _get(
          _path(channelId, 'records'),
          query: <String, dynamic>{'combo': comboKey},
        ),
      );

  @override
  Future<LapTelemetry> telemetry(String channelId, String lapId) async {
    final Response<List<int>> response = await _dio.get<List<int>>(
      _path(channelId, 'laps/$lapId/package'),
      options: Options(
        responseType: ResponseType.bytes,
        receiveTimeout: const Duration(seconds: 40),
      ),
    );
    return compute(
      LapTelemetry.decode,
      Uint8List.fromList(response.data ?? const <int>[]),
    );
  }
}
