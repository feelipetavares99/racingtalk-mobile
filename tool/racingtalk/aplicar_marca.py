"""Applies the RacingTalk identity to a Fluxer mobile checkout.

Usage: python tool/racingtalk/aplicar_marca.py <folder with the RacingTalk brand files>
Every replacement must match, so an upstream change that moves a line stops the script.
"""
import json
import pathlib
import re
import shutil
import sys

from PIL import Image, ImageDraw

ROOT = pathlib.Path(__file__).resolve().parents[2]
BRAND = pathlib.Path(sys.argv[1]).resolve()
HOST = 'chat.racingtalk.com.br'
BUNDLE = 'br.com.racingtalk.app'
CARBON, ORANGE = '#0E0E10', '#FF5A1F'
LINES = [(5, 5, 302, 216), (113, 43, 394.25, 243), (116, 44.25, 302.5, 44.25), (226.75, 164, 64.25, 280), (63, 281, 302.5, 281)]


def edit(path, *subs):
    file = ROOT / path
    text = file.read_bytes().decode('utf-8')
    for pattern, new in subs:
        text, count = re.subn(pattern, lambda m, n=new: m.expand(n), text)
        if not count:
            raise SystemExit(f'{path}: nothing matches {pattern!r}')
    file.write_bytes(text.encode('utf-8'))


def symbol_svg(color, size=512):
    zoom = size / 512
    lines = ''.join(f'<line x1="{a}" y1="{b}" x2="{c}" y2="{d}"/>' for a, b, c, d in LINES)
    return ('<svg xmlns="http://www.w3.org/2000/svg" fill="none" viewBox="0 0 %d %d">' % (size, size) +
            f'<g transform="translate({97.28 * zoom:g} {142.52 * zoom:g}) scale({0.79 * zoom:g})" stroke="{color}" stroke-width="14" stroke-linecap="round">{lines}</g></svg>\n')


def symbol_png(path, width, height, background=None, zoom=1.0, color=ORANGE):
    big = 4
    image = Image.new('RGBA', (width * big, height * big), background or (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    unit = min(width, height) * big / 512 * zoom
    left, top = width * big / 2 - 256 * unit, height * big / 2 - 256 * unit
    radius = 7 * 0.79 * unit
    for a, b, c, d in LINES:
        points = [(left + (97.28 + x * 0.79) * unit, top + (142.52 + y * 0.79) * unit) for x, y in ((a, b), (c, d))]
        draw.line(points, fill=color, width=round(radius * 2))
        for x, y in points:
            draw.ellipse((x - radius, y - radius, x + radius, y + radius), fill=color)
    image.resize((width, height), Image.LANCZOS).save(path)


# Server
edit('lib/core/instance/instance_constants.dart',
     (r"https://fluxer\.com/api/v1", f'https://{HOST}/api'),
     (r"wss://gateway\.fluxer\.com", f'wss://{HOST}/gateway'),
     (r"defaultInstanceInputUrl = 'fluxer\.com'", f"defaultInstanceInputUrl = '{HOST}'"),
     (r"https://fluxer\.com/terms", f'https://{HOST}/termos'),
     (r"https://fluxer\.com/privacy", f'https://{HOST}/privacidade'),
     (r"https://fluxer\.com/help", f'https://{HOST}/seguranca'),
     (r"defaultProductName = 'Fluxer'", "defaultProductName = 'RacingTalk'"),
     (r"'Plutonium'", "'Premium'"))
edit('lib/core/instance/instance_endpoints.dart',
     (r"https://fluxerusercontent\.com", f'https://{HOST}/media'),
     (r"https://fluxerstatic\.com", f'https://{HOST}'),
     (r"https://(web\.)?fluxer\.app", f'https://{HOST}'))
edit('lib/core/push/web_push/web_push_relay.dart',
     (r"https://push\.fluxer\.com", f'https://{HOST}'),
     (r"https://fluxer\.com/push-relay", f'https://{HOST}/privacidade'))
edit('lib/core/constants/external_urls.dart',
     (r"https://fluxer\.com/download", f'https://{HOST}/download'),
     (r"https://fluxer\.com", f'https://{HOST}'))
edit('lib/core/constants/contact_emails.dart', (r"support@fluxer\.com", 'suporte@tavares.racing'))
edit('lib/features/settings/presentation/user_settings_nav.dart', (r"https://feedback\.fluxer\.com", 'mailto:suporte@tavares.racing'))
# In-app links keep the fluxer: scheme, which the server and the web app still send
edit('lib/core/deep_links/path_policy.dart',
     (r"  'fluxer\.com',", f"  '{HOST}',\n  'fluxer.com',"))
edit('lib/core/utils/channel_jump_link.dart', (r"  'fluxer\.com',", f"  '{HOST}',\n  'fluxer.com',"))
edit('lib/features/guilds/utils/invites/link_parser.dart', (r"  'https://fluxer\.app/invite',", f"  'https://{HOST}/invite',\n  'https://fluxer.app/invite',"))
edit('lib/core/api/fluxer_client_properties.dart', (r"'Fluxer (Android|iOS|Client)'", r"'RacingTalk \1'"))

# iPhone identity. The empty team makes signing fail until the RacingTalk team ID is set.
edit('ios/Runner.xcodeproj/project.pbxproj',
     (r"com\.fluxer\.canary", f'{BUNDLE}.canary'),
     (r"com\.fluxer(?![A-Za-z])", BUNDLE),
     (r"DEVELOPMENT_TEAM = 3G5837T29K", 'DEVELOPMENT_TEAM = ""'),
     (r'\t*ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES = "[^"]*";\r?\n', ''),
     (r'"Fluxer (Beta|Canary|Screen Share)"', r'"RacingTalk \1"'),
     (r'"Share to Fluxer"', '"Enviar para o RacingTalk"'),
     (r"CFBundleDisplayName = Fluxer;", 'CFBundleDisplayName = RacingTalk;'))
for path in ('ios/BroadcastExtension/BroadcastExtension.entitlements', 'ios/BroadcastExtension/SampleHandler.swift',
             'ios/NotificationService/NotificationService.entitlements', 'ios/Shared/PushNotificationPayload.swift',
             'ios/ShareExtension/ShareExtension.entitlements'):
    edit(path, (r"com\.fluxer(?![A-Za-z])", BUNDLE))
edit('ios/Runner/Runner.entitlements',
     (r"com\.fluxer(?![A-Za-z])", BUNDLE),
     (r"\t\t<string>applinks:[^<]*</string>\r?\n(\t\t<string>applinks:[^<]*</string>\r?\n)*", f'\t\t<string>applinks:{HOST}</string>\n'),
     (r"\t\t<string>webcredentials:[^<]*</string>\r?\n(\t\t<string>webcredentials:[^<]*</string>\r?\n)*", f'\t\t<string>webcredentials:{HOST}</string>\n'))
edit('ios/Runner/Info.plist',
     (r"com\.fluxer(?![A-Za-z])", BUNDLE),
     (r"<string>fluxer</string>", '<string>racingtalk</string>'),
     (r"\bFluxer\b", 'RacingTalk'))

# Texts: the product name, never keys or class names
names = [n for n in (ROOT / 'ios').rglob('*.xcstrings') if 'Pods' not in n.parts]
names += (ROOT / 'ios').rglob('*.lproj/*.strings')
names += (ROOT / 'lib/l10n').rglob('*.arb')
names += (ROOT / 'lib/l10n/generated').rglob('*.dart')
for file in names:
    text = file.read_bytes().decode('utf-8')
    file.write_bytes(re.sub(r"(?<![A-Za-z0-9_])Fluxer(?![A-Za-z0-9_])", 'RacingTalk', text).encode('utf-8'))
for file in [n for n in names if n.suffix in ('.arb', '.xcstrings')]:
    json.loads(file.read_bytes())

# Opening lines
quotes = ROOT / 'lib/features/shell/utils/splash_quotes.dart'
text = quotes.read_bytes().decode('utf-8')
start, end = text.index('const List<SplashQuote> _baseSplashQuotes'), text.index('SplashQuote pickRandomSplashQuote()')
lines = ['Aquecendo os pneus...', 'Conferindo a pressão dos pneus...', 'Abrindo o box...', 'Rádio ligado. Pode falar.', 'Alinhando no grid...']
body = ''.join(f"  SplashQuote(text: '{line}', source: 'RacingTalk'),\n" for line in lines)
quotes.write_bytes((text[:start] + 'const List<SplashQuote> _baseSplashQuotes = <SplashQuote>[\n' + body
                    + '];\n\nList<SplashQuote> buildSplashQuotes() =>\n    List<SplashQuote>.from(_baseSplashQuotes);\n\n' + text[end:]).encode('utf-8'))

# Icons and logos
images = ROOT / 'assets/images'
(images / 'fluxer-logo-monochrome.svg').write_text(symbol_svg('currentColor'), 'utf-8')
(images / 'fluxer-symbol.svg').write_text(symbol_svg(ORANGE), 'utf-8')
shutil.copyfile(BRAND / 'nome-monocromatico.svg', images / 'fluxer-logo-text.svg')
shutil.copyfile(BRAND / 'logo-monocromatico.svg', images / 'fluxer-logo-wordmark-monochrome.svg')
size = Image.open(images / 'app_icon.png').size
symbol_png(images / 'app_icon.png', *size, background=CARBON)
default = next((images / 'app_icon_previews/ios').glob('default.png'))
symbol_png(default, *Image.open(default).size, background=CARBON)
for name in ('AppIcon.icon', 'CanaryAppIcon.icon'):
    icon = ROOT / 'ios/Runner' / name
    for old in (icon / 'Assets').iterdir():
        old.unlink()
    # Icon Composer files use a 1024 pt canvas
    (icon / 'Assets/Vector.svg').write_text(symbol_svg(ORANGE, 1024), 'utf-8')
    (icon / 'icon.json').write_text(json.dumps({
        'fill': {'solid': 'srgb:0.05490,0.05490,0.06275,1.00000'},
        'groups': [{'layers': [{'image-name': 'Vector.svg', 'name': 'Vector'}],
                    'shadow': {'kind': 'none', 'opacity': 0.5}, 'translucency': {'enabled': False, 'value': 0.5}}],
        'supported-platforms': {'circles': ['watchOS'], 'squares': 'shared'}}, indent=2) + '\n', 'utf-8')
for file in (ROOT / 'ios/Runner/Assets.xcassets/LaunchImage.imageset').glob('*.png'):
    symbol_png(file, *Image.open(file).size)
for file in (ROOT / 'ios/Runner/Assets.xcassets/CallKitLogo.imageset').glob('*.png'):
    symbol_png(file, *Image.open(file).size, zoom=1.4, color='#FFFFFF')

# Only our icon in the icon picker
catalog = ROOT / 'lib/features/settings/domain/app_icon_catalog_ios.dart'
text = catalog.read_bytes().decode('utf-8')
first = text.index('AppIconChoice _iosDefaultBrutalistAppIconChoice()')
text = text[:first] + '''List<AppIconChoice> iosAppIconChoiceCatalog() {
  return [
    AppIconChoice(
      alternateIconName: null,
      previewAssetPath: appIconPreviewIosDefault(),
      label: (FluxerLocalizations l10n) => l10n.appIconOptionDefault,
    ),
  ];
}
'''
catalog.write_bytes(text.replace("import 'package:fluxer_app/core/build/app_build_config.dart';\n", '').encode('utf-8'))
print('RacingTalk identity applied')
