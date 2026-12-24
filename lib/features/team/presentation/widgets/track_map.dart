import 'dart:math' as math;
import 'dart:typed_data';

import 'package:fluxer_app/core/theme/fluxer_theme_extension.dart';
import 'package:fluxer_app/features/team/domain/lap_comparison.dart';
import 'package:fluxer_app/features/team/domain/lap_telemetry.dart';
import 'package:fluxer_app/features/team/presentation/team_colors.dart';
import 'package:fluxer_app/features/team/presentation/team_texts.dart';
import 'package:fluxer_app/features/team/presentation/widgets/lap_chart.dart';
import 'package:fluxer_app/features/team/presentation/widgets/lap_view_controller.dart';
import 'package:fluxer_app/features/team/presentation/widgets/team_widgets.dart';
import 'package:fluxer_app/material_ui.dart';

/// Less than this, in seconds, counts as the same time in a zone.
const double kSameTimeSeconds = 0.02;

/// The driven line seen from above, coloured by what each zone gained or lost.
class TrackMap extends StatelessWidget {
  const TrackMap({
    required this.lap,
    required this.controller,
    this.comparison,
    this.onZoneTap,
    this.height = 220,
    super.key,
  });

  final LapTelemetry lap;
  final LapComparison? comparison;
  final LapViewController controller;
  final ValueChanged<int>? onZoneTap;
  final double height;

  @override
  Widget build(BuildContext context) {
    final TeamTexts texts = TeamTexts.of(context);
    if (!lap.hasMap) {
      return TeamHint(texts.noMap);
    }
    final TeamColors colors = TeamColors.of(context);
    final LapComparison? comparison = this.comparison;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Semantics(
          label: texts.trackMap,
          image: true,
          child: SizedBox(
            height: height,
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                final _TrackShape shape = _TrackShape(lap, constraints.biggest);
                return GestureDetector(
                  onTapUp: comparison == null || onZoneTap == null
                      ? null
                      : (TapUpDetails details) {
                          final double? fraction = shape.nearest(
                            details.localPosition,
                          );
                          if (fraction != null) {
                            _tapZone(comparison, fraction);
                          }
                        },
                  child: CustomPaint(
                    size: Size.infinite,
                    painter: _TrackPainter(
                      shape: shape,
                      comparison: comparison,
                      controller: controller,
                      colors: colors,
                      neutral: context.colors.textTertiary,
                      cursor: context.colors.textPrimary,
                      surface: context.colors.backgroundPrimary,
                      labels: context.textStyles.timestamp.copyWith(
                        color: context.colors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        if (comparison != null) ...<Widget>[
          SizedBox(height: context.layout.s2),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: context.layout.s4,
            children: <Widget>[
              _LegendItem(color: colors.lost, label: texts.lostTime),
              _LegendItem(color: colors.gained, label: texts.gainedTime),
              _LegendItem(
                color: context.colors.textTertiary,
                label: texts.sameTime,
              ),
            ],
          ),
        ],
      ],
    );
  }

  void _tapZone(LapComparison comparison, double fraction) {
    final int index = comparison.zones.indexWhere(
      (ZoneDifference difference) => fraction <= difference.zone.end,
    );
    if (index >= 0) {
      onZoneTap?.call(index);
    }
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: <Widget>[
      LapDot(color: color),
      SizedBox(width: context.layout.s1),
      TeamHint(label),
    ],
  );
}

/// The line fitted to the space, north up, with the same scale on both axes.
class _TrackShape {
  _TrackShape(this.lap, Size size) : points = _fit(lap.x!, lap.y!, size);

  static const double _margin = 18;

  final LapTelemetry lap;
  final List<Offset> points;

  static List<Offset> _fit(Float64List x, Float64List y, Size size) {
    double left = double.infinity;
    double right = double.negativeInfinity;
    double bottom = double.infinity;
    double top = double.negativeInfinity;
    for (int i = 0; i < x.length; i++) {
      left = math.min(left, x[i]);
      right = math.max(right, x[i]);
      bottom = math.min(bottom, y[i]);
      top = math.max(top, y[i]);
    }
    final double scale = math.min(
      (size.width - 2 * _margin) / math.max(right - left, 1),
      (size.height - 2 * _margin) / math.max(top - bottom, 1),
    );
    final Offset middle = Offset((left + right) / 2, (bottom + top) / 2);
    final Offset center = size.center(Offset.zero);
    final int step = math.max(1, x.length ~/ 900);
    return <Offset>[
      for (int i = 0; i < x.length; i += step)
        center +
            Offset((x[i] - middle.dx) * scale, (middle.dy - y[i]) * scale),
    ];
  }

  Offset at(double fraction) =>
      points[(fraction.clamp(0.0, 1.0) * (points.length - 1)).round()];

  /// The lap fraction under a finger, null when it is far from the line.
  double? nearest(Offset position) {
    int best = 0;
    for (int i = 1; i < points.length; i++) {
      if ((points[i] - position).distanceSquared <
          (points[best] - position).distanceSquared) {
        best = i;
      }
    }
    return (points[best] - position).distance > 44
        ? null
        : best / (points.length - 1);
  }
}

class _TrackPainter extends CustomPainter {
  _TrackPainter({
    required this.shape,
    required this.comparison,
    required this.controller,
    required this.colors,
    required this.neutral,
    required this.cursor,
    required this.surface,
    required this.labels,
  }) : super(
         repaint: Listenable.merge(<Listenable>[controller, controller.cursor]),
       );

  final _TrackShape shape;
  final LapComparison? comparison;
  final LapViewController controller;
  final TeamColors colors;
  final Color neutral;
  final Color cursor;
  final Color surface;
  final TextStyle labels;

  @override
  void paint(Canvas canvas, Size size) {
    final LapComparison? comparison = this.comparison;
    if (comparison == null || comparison.zones.isEmpty) {
      _stretch(canvas, 0, 1, neutral, 5);
    } else {
      for (final (int index, ZoneDifference difference)
          in comparison.zones.indexed) {
        final Color color = difference.lostSeconds > kSameTimeSeconds
            ? colors.lost
            : difference.lostSeconds < -kSameTimeSeconds
            ? colors.gained
            : neutral;
        final bool faded = controller.zone != null && controller.zone != index;
        _stretch(
          canvas,
          difference.zone.start,
          difference.zone.end,
          faded ? color.withValues(alpha: 0.35) : color,
          controller.zone == index ? 8 : 5,
        );
      }
      for (final ZoneDifference difference in comparison.zones) {
        _number(canvas, size, difference.zone);
      }
    }
    final double? point = controller.cursor.value;
    if (point != null) {
      final Offset at = shape.at(point);
      canvas
        ..drawCircle(at, 8, Paint()..color = surface)
        ..drawCircle(at, 6, Paint()..color = cursor);
    }
  }

  void _stretch(
    Canvas canvas,
    double from,
    double to,
    Color color,
    double width,
  ) {
    final int last = shape.points.length - 1;
    final Path path = Path()
      ..addPolygon(
        shape.points.sublist((from * last).round(), (to * last).round() + 1),
        false,
      );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );
  }

  /// The zone number beside its slowest point, away from the middle of the
  /// drawing.
  void _number(Canvas canvas, Size size, TrackZone zone) {
    final Offset at = shape.at(zone.apex);
    final Offset outwards = at - size.center(Offset.zero);
    final double distance = outwards.distance;
    final TextPainter painter = TextPainter(
      text: TextSpan(text: '${zone.number}', style: labels),
      textDirection: TextDirection.ltr,
    )..layout();
    final Offset center =
        at + (distance < 1 ? const Offset(0, -14) : outwards / distance * 14);
    painter
      ..paint(canvas, center - Offset(painter.width / 2, painter.height / 2))
      ..dispose();
  }

  @override
  bool shouldRepaint(_TrackPainter old) =>
      old.shape.lap != shape.lap ||
      old.comparison != comparison ||
      old.controller != controller ||
      old.neutral != neutral ||
      old.shape.points.first != shape.points.first;
}
