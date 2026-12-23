import 'package:fluxer_app/core/build/app_build_config.dart';
import 'package:fluxer_app/features/settings/domain/app_icon_choice.dart';
import 'package:fluxer_app/features/settings/domain/app_icon_preview_assets.dart';
import 'package:fluxer_app/l10n/generated/fluxer_localizations.dart';

const String kIosStarfieldAlternateIconName = 'AppIconStarfield';
const String kIosSwedenAlternateIconName = 'AppIconSweden';
const String kIosGreyscaleAlternateIconName = 'AppIconGreyscale';
const String kIosRainbowAlternateIconName = 'AppIconRainbow';
const String kIosWavesAlternateIconName = 'AppIconWaves';
const String kIosChromaticAberrationAlternateIconName =
    'AppIconChromaticAberration';
const String kIosDefaultBrutalistAlternateIconName = 'AppIconDefaultBrutalist';
const String kIosGreyscaleBrutalistAlternateIconName =
    'AppIconGreyscaleBrutalist';
const String kIosCanaryBrutalistAlternateIconName = 'AppIconCanaryBrutalist';

List<AppIconChoice> iosAppIconChoiceCatalog() {
  return [
    AppIconChoice(
      alternateIconName: null,
      previewAssetPath: appIconPreviewIosDefault(),
      label: (FluxerLocalizations l10n) => l10n.appIconOptionDefault,
    ),
  ];
}
