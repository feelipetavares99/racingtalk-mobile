import 'package:fluxer_app/material_ui.dart';

/// Chart colours. Each pair keeps apart for colour-blind readers, and the
/// screens always repeat the meaning in words or signs.
class TeamColors {
  const TeamColors._({
    required this.lap,
    required this.rival,
    required this.lost,
    required this.gained,
  });

  factory TeamColors.of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? _dark : _light;

  static const TeamColors _dark = TeamColors._(
    lap: Color(0xFFFF5A1F),
    rival: Color(0xFF3D9BF0),
    lost: Color(0xFFE5484D),
    gained: Color(0xFF12A594),
  );

  static const TeamColors _light = TeamColors._(
    lap: Color(0xFFE04400),
    rival: Color(0xFF1670C9),
    lost: Color(0xFFE5484D),
    gained: Color(0xFF12A594),
  );

  /// The lap being analysed.
  final Color lap;

  /// The lap it is compared with.
  final Color rival;
  final Color lost;
  final Color gained;
}
