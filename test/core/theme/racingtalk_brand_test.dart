import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:fluxer_app/core/theme/color_editor.dart';
import 'package:fluxer_app/core/theme/fluxer_color_theme.dart';
import 'package:fluxer_app/core/theme/fluxer_theme_mode.dart';
import 'package:fluxer_app/core/theme/providers/theme_preference_provider.dart';
import 'package:fluxer_app/core/theme/racingtalk_brand.dart';
import 'package:fluxer_app/material_ui.dart';

double _contrast(Color a, Color b) {
  final double la = a.computeLuminance();
  final double lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  final ThemePreferenceState state = ThemePreferenceState();
  final Map<FluxerThemeMode, FluxerColorTheme> themes = {
    FluxerThemeMode.dark: state.darkColorTheme,
    FluxerThemeMode.darkLegacy: state.darkLegacyColorTheme,
    FluxerThemeMode.coal: state.coalColorTheme,
    FluxerThemeMode.light: state.lightColorTheme,
  };

  for (final MapEntry(key: mode, value: colors) in themes.entries) {
    test('${mode.name} uses the RacingTalk orange', () {
      expect(colors.brandPrimary, RacingTalkBrand.orange);
      expect(colors.accentPrimary, RacingTalkBrand.orange);
      expect(baseColorThemeForMode(mode).brandPrimary, colors.brandPrimary);
      expect(baseColorThemeForMode(mode).textLink, colors.textLink);
    });

    test('${mode.name} keeps buttons and links readable', () {
      expect(
        _contrast(colors.brandPrimaryFill, colors.brandPrimary),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrast(colors.textLink, colors.backgroundPrimary),
        greaterThanOrEqualTo(4.5),
      );
    });
  }
}
