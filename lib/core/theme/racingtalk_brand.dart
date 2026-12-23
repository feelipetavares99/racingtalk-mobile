import 'package:fluxer_app/core/theme/fluxer_color_theme.dart';
import 'package:fluxer_app/core/theme/fluxer_theme_mode.dart';
import 'package:fluxer_app/material_ui.dart';

/// RacingTalk colours, the same ones the desktop and web apps derive from the
/// brand orange in `InstanceBrandColors.ts`.
abstract final class RacingTalkBrand {
  static const Color orange = Color(0xFFFF5A1F);
  static const Color orangePressed = Color(0xFFEC4C12);
  static const Color onOrange = Color(0xFF141414);
  static const Color carbon = Color(0xFF0E0E10);
  static const Color carbonWeave = Color(0xFF17171A);
}

/// Replaces the Fluxer brand colours of a generated theme.
FluxerColorTheme applyRacingTalkBrand(
  FluxerColorTheme base, {
  required FluxerThemeMode mode,
  double saturationFactor = 1,
}) {
  Color tone(Color color) {
    if (saturationFactor == 1) {
      return color;
    }
    final HSLColor hsl = HSLColor.fromColor(color);
    return hsl
        .withSaturation((hsl.saturation * saturationFactor).clamp(0.0, 1.0))
        .toColor();
  }

  final bool light = mode == FluxerThemeMode.light;
  final Color primary = tone(RacingTalkBrand.orange);
  final Color link = tone(switch (mode) {
    FluxerThemeMode.light => const Color(0xFF962700),
    FluxerThemeMode.coal => const Color(0xFFFF703C),
    FluxerThemeMode.darkLegacy => const Color(0xFFFFB499),
    FluxerThemeMode.dark || FluxerThemeMode.system => const Color(0xFFFFA686),
  });
  Color linkFill(Color fill) => link.withValues(alpha: fill.a);

  return base.copyWith(
    brandPrimary: primary,
    brandSecondary: tone(RacingTalkBrand.orangePressed),
    brandPrimaryLight: light ? link : tone(const Color(0xFFFFC5B1)),
    brandPrimaryFill: RacingTalkBrand.onOrange,
    textOnBrandPrimary: RacingTalkBrand.onOrange,
    accentPrimary: primary,
    serverIconActive: primary,
    switchThumbCheckedIcon: primary,
    textLink: link,
    accentInfo: link,
    markupMentionText: link,
    markupMentionFill: linkFill(base.markupMentionFill),
    markupInteractiveHoverText: link,
    markupInteractiveHoverFill: linkFill(base.markupInteractiveHoverFill),
    markupJumpLinkText: link,
    markupJumpLinkFill: linkFill(base.markupJumpLinkFill),
    markupJumpLinkHoverFill: linkFill(base.markupJumpLinkHoverFill),
  );
}
