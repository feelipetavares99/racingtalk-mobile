import 'dart:async';
import 'dart:ui' show lerpDouble;

import 'package:flutter/scheduler.dart';
import 'package:fluxer_app/core/theme/color_utils.dart';
import 'package:fluxer_app/core/theme/racingtalk_brand.dart';
import 'package:fluxer_app/features/ui/background/carbon_background.dart';
import 'package:fluxer_app/features/ui/icons/instance_branding_image.dart';
import 'package:fluxer_app/material_ui.dart';

class SplashRevealOverlay {
  SplashRevealOverlay._();

  static const double logoSize = 85;
  static const double pulseScale = 0.8;
  static const double expandScale = 500;
  static const double pulseEndFraction = 0.08;
  static const double shellStartScale = 1.1;
  static const double symbolViewBox = 512;
  static const Duration totalDuration = Duration(milliseconds: 800);
  static const Duration fadeOnlyDuration = Duration(milliseconds: 350);
  static const Duration reducedMotionDuration = Duration(milliseconds: 300);
  static const int maxTickMicros = 32000;

  static final Color silhouetteSymbolColor = ColorUtils.dim(
    RacingTalkBrand.orange,
    0.3,
  );

  static void show({
    required BuildContext context,
    required Color coverColor,
    required Color logoBrandColor,
    required Color logoBrandSymbolColor,
    required Offset logoCenterGlobal,
    required bool useLogoZoomTransition,
    VoidCallback? onComplete,
    bool? animationsEnabled,
  }) {
    final bool enabled =
        animationsEnabled ?? !MediaQuery.disableAnimationsOf(context);

    final OverlayState overlay = Overlay.of(context, rootOverlay: true);
    late final OverlayEntry entry;
    var finished = false;
    Timer? failsafe;
    void finish() {
      if (finished) {
        return;
      }
      finished = true;
      failsafe?.cancel();
      failsafe = null;
      if (entry.mounted) {
        entry.remove();
      }
      onComplete?.call();
    }

    final Duration revealDuration = !enabled
        ? SplashRevealOverlay.reducedMotionDuration
        : useLogoZoomTransition
        ? SplashRevealOverlay.totalDuration
        : SplashRevealOverlay.fadeOnlyDuration;
    entry = OverlayEntry(
      builder: (BuildContext overlayContext) {
        return _SplashRevealOverlayWidget(
          coverColor: coverColor,
          logoBrandColor: logoBrandColor,
          logoBrandSymbolColor: logoBrandSymbolColor,
          logoCenterGlobal: logoCenterGlobal,
          useLogoZoomTransition: useLogoZoomTransition,
          reducedMotion: !enabled,
          onComplete: finish,
          onDispose: () {
            failsafe?.cancel();
            failsafe = null;
          },
        );
      },
    );
    overlay.insert(entry);
    failsafe = Timer(
      revealDuration + const Duration(milliseconds: 400),
      finish,
    );
  }
}

class _SplashRevealOverlayWidget extends StatefulWidget {
  const _SplashRevealOverlayWidget({
    required this.coverColor,
    required this.logoBrandColor,
    required this.logoBrandSymbolColor,
    required this.logoCenterGlobal,
    required this.useLogoZoomTransition,
    required this.reducedMotion,
    required this.onComplete,
    this.onDispose,
  });

  final Color coverColor;
  final Color logoBrandColor;
  final Color logoBrandSymbolColor;
  final Offset logoCenterGlobal;
  final bool useLogoZoomTransition;
  final bool reducedMotion;
  final VoidCallback onComplete;
  final VoidCallback? onDispose;

  @override
  State<_SplashRevealOverlayWidget> createState() =>
      _SplashRevealOverlayWidgetState();
}

class _SplashRevealOverlayWidgetState extends State<_SplashRevealOverlayWidget>
    with SingleTickerProviderStateMixin {
  Ticker? _ticker;
  Duration _lastElapsed = Duration.zero;
  double _progress = 0;

  Duration get _duration {
    if (widget.reducedMotion) {
      return SplashRevealOverlay.reducedMotionDuration;
    }
    if (!widget.useLogoZoomTransition) {
      return SplashRevealOverlay.fadeOnlyDuration;
    }
    return SplashRevealOverlay.totalDuration;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _ticker != null) {
        return;
      }
      _ticker = createTicker(_onTick);
      _ticker!.start();
    });
  }

  @override
  void dispose() {
    widget.onDispose?.call();
    _ticker?.dispose();
    super.dispose();
  }

  void _onTick(Duration elapsed) {
    if (!mounted) {
      return;
    }
    final int dt = (elapsed - _lastElapsed).inMicroseconds.clamp(
      0,
      SplashRevealOverlay.maxTickMicros,
    );
    _lastElapsed = elapsed;

    final double next = (_progress + dt / _duration.inMicroseconds).clamp(
      0.0,
      1.0,
    );

    setState(() => _progress = next);
    if (next >= 1) {
      _ticker?.stop();
      widget.onComplete();
    }
  }

  bool _isExpandPhase() {
    if (widget.reducedMotion || !widget.useLogoZoomTransition) {
      return false;
    }
    return _progress > SplashRevealOverlay.pulseEndFraction;
  }

  Offset _localCenter() {
    final RenderObject? renderObject = context.findRenderObject();
    if (renderObject is! RenderBox || !renderObject.hasSize) {
      return widget.logoCenterGlobal;
    }
    return renderObject.globalToLocal(widget.logoCenterGlobal);
  }

  static const Widget _carbon = RepaintBoundary(
    child: CarbonBackground(),
  );

  ({Color fill, Color symbol}) _logoColors(double t) {
    final Color fill = Color.lerp(widget.logoBrandColor, widget.coverColor, t)!;
    final Color symbol = Color.lerp(
      widget.logoBrandSymbolColor,
      SplashRevealOverlay.silhouetteSymbolColor,
      t,
    )!;
    return (fill: fill, symbol: symbol);
  }

  @override
  Widget build(BuildContext context) {
    final Offset center = _localCenter();
    final bool expandPhase = _isExpandPhase();
    final double scale = splashRevealLogoScale(
      _progress,
      reducedMotion: widget.reducedMotion,
      useLogoZoomTransition: widget.useLogoZoomTransition,
    );
    final double coverOpacity = splashRevealLayerOpacity(
      _progress,
      reducedMotion: widget.reducedMotion,
    );

    if (coverOpacity <= 0) {
      return const ExcludeSemantics(child: IgnorePointer());
    }

    if (expandPhase) {
      return ExcludeSemantics(
        child: IgnorePointer(
          child: Stack(
            fit: StackFit.expand,
            children: [
              Opacity(opacity: coverOpacity, child: _carbon),
              CustomPaint(
                painter: _SplashRevealPainter(
                  symbolColor: SplashRevealOverlay.silhouetteSymbolColor,
                  center: center,
                  scale: scale,
                  symbolOpacity: splashRevealSymbolOpacity(_progress),
                ),
              ),
            ],
          ),
        ),
      );
    }

    const double logoHalf = SplashRevealOverlay.logoSize / 2;
    late final Color logoFill;
    late final Color logoSymbol;
    if (widget.reducedMotion) {
      final (:Color fill, :Color symbol) = _logoColors(
        Curves.easeOut.transform(_progress),
      );
      logoFill = fill;
      logoSymbol = symbol;
    } else {
      final (:Color fill, :Color symbol) = _logoColors(
        Curves.easeInCubic.transform(
          (_progress / SplashRevealOverlay.pulseEndFraction).clamp(0.0, 1.0),
        ),
      );
      logoFill = fill;
      logoSymbol = symbol;
    }

    return ExcludeSemantics(
      child: IgnorePointer(
        child: Stack(
          fit: StackFit.expand,
          children: [
            Opacity(opacity: coverOpacity, child: _carbon),
            Positioned(
              left: center.dx - logoHalf,
              top: center.dy - logoHalf,
              width: SplashRevealOverlay.logoSize,
              height: SplashRevealOverlay.logoSize,
              child: Opacity(
                opacity: coverOpacity,
                child: Transform.scale(
                  scale: scale,
                  child: InstanceBrandMark(
                    size: SplashRevealOverlay.logoSize,
                    backgroundColor: logoFill,
                    symbolColor: logoSymbol,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SplashRevealPainter extends CustomPainter {
  _SplashRevealPainter({
    required this.symbolColor,
    required this.center,
    required this.scale,
    required this.symbolOpacity,
  });

  final Color symbolColor;
  final Offset center;
  final double scale;
  final double symbolOpacity;

  @override
  void paint(Canvas canvas, Size size) {
    if (symbolOpacity <= 0) {
      return;
    }

    const double symbolScale =
        SplashRevealOverlay.logoSize / SplashRevealOverlay.symbolViewBox;
    canvas
      ..clipRect(Offset.zero & size)
      ..save()
      ..translate(center.dx, center.dy)
      ..scale(scale)
      ..translate(
        -SplashRevealOverlay.logoSize / 2,
        -SplashRevealOverlay.logoSize / 2,
      )
      ..scale(symbolScale)
      ..drawPath(
        splashRevealSymbolPath(),
        Paint()
          ..color = symbolColor.withValues(alpha: symbolOpacity)
          ..style = PaintingStyle.fill
          ..isAntiAlias = true,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(covariant _SplashRevealPainter oldDelegate) {
    return oldDelegate.scale != scale ||
        oldDelegate.symbolOpacity != symbolOpacity ||
        oldDelegate.center != center ||
        oldDelegate.symbolColor != symbolColor;
  }
}

const String _kSymbolPathData =
    'M104.43 141.96 339.06 308.65C341.55 310.42 342.14 313.87 340.37 316.36C338.6 318.85 335.15 319.44 332.66 317.67C332.66 317.67 98.03 150.98 98.03 150.98C95.54 149.21 94.95 145.76 96.72 143.27C98.49 140.78 101.94 140.19 104.43 141.96Z'
    'M189.75 171.98 411.94 329.98C414.43 331.75 415.01 335.21 413.24 337.69C411.47 340.18 408.02 340.77 405.53 339C405.53 339 183.35 181 183.35 181C180.86 179.23 180.27 175.77 182.04 173.29C183.81 170.8 187.27 170.21 189.75 171.98Z'
    'M188.92 171.95 336.25 171.95C339.31 171.95 341.78 174.42 341.78 177.48C341.78 180.53 339.31 183.01 336.25 183.01C336.25 183.01 188.92 183.01 188.92 183.01C185.87 183.01 183.39 180.53 183.39 177.48C183.39 174.42 185.87 171.95 188.92 171.95Z'
    'M279.63 276.58 151.25 368.22C148.76 370 145.31 369.42 143.54 366.93C141.76 364.45 142.34 360.99 144.82 359.22C144.82 359.22 273.2 267.58 273.2 267.58C275.69 265.8 279.14 266.38 280.91 268.87C282.69 271.35 282.11 274.81 279.63 276.58Z'
    'M147.05 358.98 336.25 358.98C339.31 358.98 341.78 361.46 341.78 364.51C341.78 367.56 339.31 370.04 336.25 370.04C336.25 370.04 147.05 370.04 147.05 370.04C144 370.04 141.52 367.56 141.52 364.51C141.52 361.46 144 358.98 147.05 358.98Z';

Path? _symbolPath;

Path splashRevealSymbolPath() {
  return _symbolPath ??= _parseSplashRevealSvgPath(_kSymbolPathData);
}

Path _parseSplashRevealSvgPath(String source) {
  final Path path = Path();
  final List<double> args = <double>[];
  String command = 'M';
  double cx = 0;
  double cy = 0;
  double startX = 0;
  double startY = 0;

  void apply() {
    switch (command) {
      case 'M':
      case 'm':
        final bool relative = command == 'm';
        for (int i = 0; i + 1 < args.length; i += 2) {
          if (relative) {
            cx += args[i];
            cy += args[i + 1];
          } else {
            cx = args[i];
            cy = args[i + 1];
          }
          if (i == 0) {
            path.moveTo(cx, cy);
            startX = cx;
            startY = cy;
          } else {
            path.lineTo(cx, cy);
          }
        }
      case 'C':
      case 'c':
        final bool relative = command == 'c';
        for (int i = 0; i + 5 < args.length; i += 6) {
          final double x1 = relative ? cx + args[i] : args[i];
          final double y1 = relative ? cy + args[i + 1] : args[i + 1];
          final double x2 = relative ? cx + args[i + 2] : args[i + 2];
          final double y2 = relative ? cy + args[i + 3] : args[i + 3];
          final double x = relative ? cx + args[i + 4] : args[i + 4];
          final double y = relative ? cy + args[i + 5] : args[i + 5];
          path.cubicTo(x1, y1, x2, y2, x, y);
          cx = x;
          cy = y;
        }
      case 'Z':
      case 'z':
        path.close();
        cx = startX;
        cy = startY;
    }
    args.clear();
  }

  final Iterable<RegExpMatch> tokens = RegExp(
    r'([MmZzCc])|([+-]?(?:\d+\.?\d*|\.\d+)(?:[eE][+-]?\d+)?)',
  ).allMatches(source);
  for (final RegExpMatch token in tokens) {
    final String? nextCommand = token.group(1);
    if (nextCommand != null) {
      apply();
      command = nextCommand;
      continue;
    }
    args.add(double.parse(token.group(2)!));
  }
  apply();
  return path;
}

double splashRevealFadePhaseProgress(double progress) {
  if (progress <= SplashRevealOverlay.pulseEndFraction) {
    return 0;
  }
  return ((progress - SplashRevealOverlay.pulseEndFraction) /
          (1 - SplashRevealOverlay.pulseEndFraction))
      .clamp(0.0, 1.0);
}

double splashRevealLogoScale(
  double progress, {
  required bool reducedMotion,
  required bool useLogoZoomTransition,
}) {
  if (reducedMotion || !useLogoZoomTransition) {
    return 1;
  }
  if (progress <= SplashRevealOverlay.pulseEndFraction) {
    final double t = Curves.easeInCubic.transform(
      progress / SplashRevealOverlay.pulseEndFraction,
    );
    return lerpDouble(1, SplashRevealOverlay.pulseScale, t)!;
  }
  final double expandT = splashRevealFadePhaseProgress(progress);
  return lerpDouble(
    SplashRevealOverlay.pulseScale,
    SplashRevealOverlay.expandScale,
    Curves.easeInCubic.transform(expandT),
  )!;
}

double splashRevealLayerOpacity(
  double progress, {
  required bool reducedMotion,
}) {
  final double p = progress.clamp(0.0, 1.0);
  if (reducedMotion) {
    return 1 - Curves.easeOut.transform(p);
  }
  if (p <= SplashRevealOverlay.pulseEndFraction) {
    return 1;
  }
  final double fadeT = splashRevealFadePhaseProgress(p);
  return 1 - Curves.easeOut.transform(fadeT);
}

double splashRevealSymbolOpacity(double progress) {
  const double fadeWindow = 0.5;
  final double windowT = (splashRevealFadePhaseProgress(progress) / fadeWindow)
      .clamp(0.0, 1.0);
  return 1 - Curves.easeInOut.transform(windowT);
}

double splashRevealShellScale(
  double progress, {
  required bool reducedMotion,
  required bool useLogoZoomTransition,
}) {
  if (reducedMotion || !useLogoZoomTransition) {
    return 1;
  }
  final double t = Curves.easeInOutCubic.transform(progress.clamp(0.0, 1.0));
  return lerpDouble(SplashRevealOverlay.shellStartScale, 1, t)!;
}
