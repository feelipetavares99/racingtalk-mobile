import 'package:flutter/widgets.dart';
import 'package:fluxer_app/features/team/domain/lap_comparison.dart';
import 'package:fluxer_app/features/team/domain/team_models.dart';

/// Texts and numbers of the team screens, in Portuguese or English.
class TeamTexts {
  const TeamTexts({required this.portuguese});

  factory TeamTexts.of(BuildContext context) => TeamTexts(
    portuguese: Localizations.localeOf(context).languageCode == 'pt',
  );

  final bool portuguese;

  static const String unknown = '–';

  String _t(String pt, String en) => portuguese ? pt : en;

  String get team => _t('Equipe', 'Team');
  String get openTeam => _t('Abrir a Equipe', 'Open Team');
  String get back => _t('Voltar', 'Back');
  String get drivers => _t('Pilotos', 'Drivers');
  String get records => _t('Recordes', 'Records');
  String get retry => _t('Tentar de novo', 'Try again');
  String get loadFailed => _t(
    'Não deu para carregar. Confira a internet e tente de novo.',
    'Could not load. Check your connection and try again.',
  );

  String get unavailable => _t('Isto não está disponível', 'Not available');
  String get unavailableBody => _t(
    'Pode ter sido apagado, ou você não tem mais acesso.',
    'It may have been removed, or you no longer have access.',
  );

  String get offTitle =>
      _t('A Equipe está desligada aqui', 'Team is off in this channel');
  String get offBody => _t(
    'Quem administra a comunidade pode ligar.',
    'Someone who manages the community can turn it on.',
  );
  String get offerTitle => _t(
    'Transformar este canal na Equipe?',
    'Turn this channel into your Team?',
  );
  String get offerBody => _t(
    'Cada piloto liga o envio de voltas no RacingTalk do PC. Depois disso, as '
        'voltas aparecem aqui sozinhas. A conversa do canal continua igual.',
    'Each driver turns on uploads in RacingTalk on their PC. After that, laps '
        'show up here on their own. The channel chat stays the same.',
  );
  String get turnOn => _t('Ligar a Equipe', 'Turn on Team');
  String get turnOnFailed => _t(
    'Não deu para ligar agora. Tente de novo.',
    'Could not turn it on. Try again.',
  );
  String get notSending => _t(
    'Suas voltas ainda não chegam aqui. Para enviar, abra este canal no '
        'RacingTalk do PC e ligue o envio de voltas.',
    'Your laps are not sent here yet. To send them, open this channel in '
        'RacingTalk on your PC and turn on uploads.',
  );
  String get noLapsTitle => _t('Nenhuma volta ainda', 'No laps yet');
  String get noLapsBody => _t(
    'Cada piloto liga o envio neste canal, no RacingTalk do PC. Depois é só '
        'andar no iRacing com ele aberto.',
    'Each driver turns on uploads for this channel in RacingTalk on their PC. '
        'Then just drive in iRacing with it open.',
  );

  String get trainingNow => _t('Treinando agora', 'Training now');
  String get bestLap => _t('Melhor volta', 'Best lap');
  String get invalid => _t('Inválida', 'Invalid');
  String get timesOnly => _t('Só os tempos', 'Times only');
  String get loadMore => _t('Ver treinos mais antigos', 'See older sessions');
  String get analyseBest =>
      _t('Analisar a melhor volta', 'Analyse the best lap');
  String showLaps(int count) => count == 1
      ? _t('Ver a volta', 'See the lap')
      : _t('Ver as $count voltas', 'See all $count laps');
  String get hideLaps => _t('Esconder voltas', 'Hide laps');
  String lapNumber(int number) => _t('Volta $number', 'Lap $number');
  String week(int laps, int seconds) => laps == 0
      ? _t('Sem voltas nesta semana', 'No laps this week')
      : _t(
          '${count(laps)} na semana\n${duration(seconds)} de treino',
          '${count(laps)} this week\n${duration(seconds)} of practice',
        );
  String count(int laps) =>
      laps == 1 ? _t('1 volta', '1 lap') : _t('$laps voltas', '$laps laps');

  String get trackAndCar => _t('Pista e carro', 'Track and car');
  String get change => _t('Trocar', 'Change');
  String get onlyYou => _t(
    'Nesta turma, cada aluno vê só o próprio tempo.',
    'In this class, each student sees only their own time.',
  );
  String get idealTitle => _t('Volta ideal da equipe', 'Team ideal lap');
  String get idealBody => _t(
    'A soma do melhor setor de cada um.',
    'The sum of the best sectors from everyone.',
  );
  String sector(int number) => _t('Setor $number', 'Sector $number');
  String get tapToAnalyse =>
      _t('Toque em um tempo para ver a volta.', 'Tap a time to see the lap.');

  String get analysis => _t('Análise da volta', 'Lap analysis');
  String get summary => _t('Resumo', 'Summary');
  String get charts => _t('Gráficos', 'Charts');
  String get data => _t('Dados', 'Data');
  String get chooseRival =>
      _t('Comparar com qual volta?', 'Compare with which lap?');
  String get compare => _t('Escolher volta', 'Choose a lap');
  String get noRival => _t(
    'Escolha outra volta desta pista para ver onde está a diferença.',
    'Choose another lap on this track to see where the difference is.',
  );
  String get noOtherLaps => _t(
    'Ainda não há outra volta nesta pista com este carro.',
    'There is no other lap on this track with this car yet.',
  );
  String get coachReference => _t('Volta de referência', 'Reference lap');
  String get teamBest => _t('Melhor da equipe', 'Team best');
  String get bestOfEach => _t('Melhor de cada piloto', 'Best of each driver');
  String get sameDriver =>
      _t('Outras voltas do mesmo piloto', 'Other laps by this driver');
  String get noTelemetry => _t(
    'Desta volta foram guardados só os tempos. Os gráficos não estão '
        'disponíveis.',
    'Only the times of this lap were saved. Charts are not available.',
  );
  String get rivalNoTelemetry => _t(
    'A outra volta não tem gráficos guardados. Escolha outra para comparar.',
    'The other lap has no saved charts. Choose another one to compare.',
  );

  String get rivalFailed => _t(
    'Não deu para carregar a outra volta.',
    'Could not load the other lap.',
  );

  String gapHeadline(double seconds) {
    if (seconds.abs() < 0.0005) {
      return _t('Mesmo tempo', 'Same time');
    }
    final String size = '${_decimal(seconds.abs(), 3)} s';
    return seconds > 0
        ? _t('$size mais lenta', '$size slower')
        : _t('$size mais rápida', '$size faster');
  }

  String get whereTime => _t('Onde o tempo ficou', 'Where the time went');
  String get whereTimeHint => _t(
    'Toque para ver o trecho nos gráficos.',
    'Tap to see that part in the charts.',
  );
  String get noLosses => _t(
    'Nenhum trecho perdeu tempo para a outra volta.',
    'No part of the track lost time to the other lap.',
  );
  String get spreadLosses => _t(
    'A diferença está espalhada pela volta toda, sem um trecho principal.',
    'The difference is spread over the whole lap, with no main spot.',
  );
  String get lostTime => _t('Perdeu tempo', 'Lost time');
  String get gainedTime => _t('Ganhou tempo', 'Gained time');
  String get sameTime => _t('Igual', 'Even');
  String get noMap => _t(
    'O desenho da pista não foi registrado nesta volta.',
    'The track shape was not recorded for this lap.',
  );
  String get trackMap => _t('Mapa da pista', 'Track map');

  /// "Corner" only when the count matches the track's own corner count.
  String zone(int number, {required bool isCorner}) => isCorner
      ? _t('Curva $number', 'Corner $number')
      : _t('Trecho $number', 'Part $number');

  /// What was different in a zone, in plain words. Never says why.
  String zoneDetails(ZoneDifference zone) {
    final List<String> parts = <String>[
      if (zone.brakeLaterM case final double metres when metres.abs() >= 3)
        metres < 0
            ? _t(
                'freou ${metres.abs().round()} m antes',
                'braked ${metres.abs().round()} m earlier',
              )
            : _t(
                'freou ${metres.round()} m depois',
                'braked ${metres.round()} m later',
              ),
      if (zone.minSpeedKmh.abs() >= 1)
        zone.minSpeedKmh < 0
            ? _t(
                'passou ${zone.minSpeedKmh.abs().round()} km/h mais devagar',
                'was ${zone.minSpeedKmh.abs().round()} km/h slower at the '
                    'slowest point',
              )
            : _t(
                'passou ${zone.minSpeedKmh.round()} km/h mais rápido',
                'was ${zone.minSpeedKmh.round()} km/h faster at the slowest '
                    'point',
              ),
      if (zone.throttleLaterM case final double metres when metres.abs() >= 5)
        metres > 0
            ? _t(
                'acelerou tudo ${metres.round()} m depois',
                'reached full throttle ${metres.round()} m later',
              )
            : _t(
                'acelerou tudo ${metres.abs().round()} m antes',
                'reached full throttle ${metres.abs().round()} m earlier',
              ),
    ];
    if (parts.isEmpty) {
      return _t(
        'A diferença está espalhada pelo trecho.',
        'The difference is spread along this part.',
      );
    }
    final String joined = parts.length == 1
        ? parts.single
        : '${parts.sublist(0, parts.length - 1).join(', ')}'
              '${_t(' e ', ' and ')}${parts.last}';
    return '${joined[0].toUpperCase()}${joined.substring(1)}.';
  }

  String get wholeLap => _t('Volta toda', 'Whole lap');
  String get chartsHint => _t(
    'Arraste o dedo no gráfico para ler os valores. Use dois dedos para '
        'aproximar.',
    'Drag a finger on a chart to read the values. Use two fingers to zoom.',
  );
  String get speed => _t('Velocidade', 'Speed');
  String get gap => _t('Diferença de tempo', 'Time gap');
  String get gapHint => _t(
    'Linha subindo: perdendo tempo. Descendo: ganhando.',
    'Line going up: losing time. Going down: gaining.',
  );
  String get brake => _t('Freio', 'Brake');
  String get throttle => _t('Acelerador', 'Throttle');
  String get gear => _t('Marcha', 'Gear');
  String get steering => _t('Volante', 'Steering');
  String get moreCharts =>
      _t('Mostrar marcha e volante', 'Show gear and steering');
  String get lessCharts =>
      _t('Esconder marcha e volante', 'Hide gear and steering');

  String get lapTimeLabel => _t('Tempo', 'Time');
  String get topSpeed => _t('Velocidade máxima', 'Top speed');
  String get fuel => _t('Combustível usado', 'Fuel used');
  String get abs => _t('Tempo com ABS', 'Time on ABS');
  String get conditionsTitle => _t('Pista e clima', 'Track and weather');
  String get trackTemp => _t('Temperatura da pista', 'Track temperature');
  String get airTemp => _t('Temperatura do ar', 'Air temperature');
  String get humidity => _t('Umidade', 'Humidity');
  String get wind => _t('Vento', 'Wind');
  String get sky => _t('Céu', 'Sky');
  String get tyresTitle => _t('Pneus', 'Tyres');
  String tyre(String wheel) => switch (wheel) {
    'LF' => _t('Dianteiro esquerdo', 'Front left'),
    'RF' => _t('Dianteiro direito', 'Front right'),
    'LR' => _t('Traseiro esquerdo', 'Rear left'),
    _ => _t('Traseiro direito', 'Rear right'),
  };
  String get notRecorded => _t('Não registrado', 'Not recorded');

  String skyName(String? value) => switch (value?.toLowerCase()) {
    null => notRecorded,
    'clear' => _t('Limpo', 'Clear'),
    'partly cloudy' => _t('Parcialmente nublado', 'Partly cloudy'),
    'mostly cloudy' => _t('Muito nublado', 'Mostly cloudy'),
    'overcast' => _t('Encoberto', 'Overcast'),
    _ => value!,
  };

  String sessionType(String? value) {
    final String type = value?.toLowerCase() ?? '';
    if (type.contains('qualify')) {
      return _t('Classificação', 'Qualifying');
    }
    if (type.contains('race') || type.contains('heat')) {
      return _t('Corrida', 'Race');
    }
    if (type.contains('test')) {
      return _t('Teste', 'Test');
    }
    if (type.contains('practice') || type.contains('warmup')) {
      return _t('Treino', 'Practice');
    }
    return _t('Sessão', 'Session');
  }

  String _decimal(double value, int digits) {
    final String text = value.toStringAsFixed(digits);
    return portuguese ? text.replaceAll('.', ',') : text;
  }

  String lapTime(int? ms) {
    if (ms == null || ms <= 0) {
      return unknown;
    }
    final int minutes = ms ~/ 60000;
    final String seconds = ((ms % 60000) ~/ 1000).toString().padLeft(2, '0');
    final String millis = (ms % 1000).toString().padLeft(3, '0');
    return '$minutes:$seconds${portuguese ? ',' : '.'}$millis';
  }

  /// "25,394" under a minute, "1:02,394" above it.
  String sectorTime(int ms) =>
      ms > 0 && ms < 60000 ? _decimal(ms / 1000, 3) : lapTime(ms);

  /// "+0,842 s", with the sign always there.
  String signedSeconds(double seconds, {int digits = 3}) {
    final double shown = double.parse(seconds.toStringAsFixed(digits));
    final String sign = shown > 0 ? '+' : (shown < 0 ? '−' : '');
    return '$sign${_decimal(shown.abs(), digits)} s';
  }

  String duration(int seconds) {
    final int minutes = (seconds / 60).round();
    if (minutes < 60) {
      return '$minutes min';
    }
    return '${minutes ~/ 60} h ${(minutes % 60).toString().padLeft(2, '0')} min';
  }

  /// Both units, always side by side.
  String temperature(double? celsius) => celsius == null
      ? notRecorded
      : '${celsius.round()} °C / ${(celsius * 9 / 5 + 32).round()} °F';

  String pressure(double? kpa) => kpa == null
      ? notRecorded
      : '${_decimal(kpa, 0)} kPa / ${_decimal(kpa * 0.1450377, 1)} psi';

  String windSpeed(double? metresPerSecond) => metresPerSecond == null
      ? notRecorded
      : '${(metresPerSecond * 3.6).round()} km/h';

  String percent(double? value) =>
      value == null ? notRecorded : '${value.round()}%';

  String speedValue(double? value) =>
      value == null ? notRecorded : '${value.round()} km/h';

  String litres(double? value) =>
      value == null ? notRecorded : '${_decimal(value, 2)} L';

  String secondsValue(double? value) =>
      value == null ? notRecorded : '${_decimal(value, 1)} s';

  /// One line with what is known, or null when nothing is.
  String? conditionsLine(TrackConditions? conditions) {
    if (conditions == null) {
      return null;
    }
    final List<String> parts = <String>[
      if (conditions.trackC != null)
        '${_t('Pista', 'Track')} ${temperature(conditions.trackC)}',
      if (conditions.sky != null) skyName(conditions.sky),
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }

  String day(DateTime? date, {required DateTime now}) {
    if (date == null) {
      return unknown;
    }
    final int days = DateTime.utc(
      now.year,
      now.month,
      now.day,
    ).difference(DateTime.utc(date.year, date.month, date.day)).inDays;
    if (days == 0) {
      return _t('Hoje', 'Today');
    }
    if (days == 1) {
      return _t('Ontem', 'Yesterday');
    }
    final String dd = date.day.toString().padLeft(2, '0');
    final String mm = date.month.toString().padLeft(2, '0');
    return portuguese ? '$dd/$mm/${date.year}' : '${date.year}-$mm-$dd';
  }
}
