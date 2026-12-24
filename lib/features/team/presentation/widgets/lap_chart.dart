import 'dart:math' as math;
import 'dart:typed_data';

import 'package:fluxer_app/core/theme/fluxer_theme_extension.dart';
import 'package:fluxer_app/features/team/domain/lap_telemetry.dart';
import 'package:fluxer_app/features/team/presentation/team_colors.dart';
import 'package:fluxer_app/features/team/presentation/widgets/lap_view_controller.dart';
import 'package:fluxer_app/features/team/presentation/widgets/team_widgets.dart';
import 'package:fluxer_app/material_ui.dart';

typedef LapSeries = ({Float64List values, Color color});

/// One measure along the lap. Every chart follows the same controller, so the
/// finger and the zoom are shared.
class LapChart extends StatelessWidget {
  const LapChart({
    required this.title,
    required this.series,
    required this.controller,
    required this.format,
    this.hint,
    this.isGap = false,
    this.stepped = false,
    this.range,
    this.height = 120,
    super.key,
  });

  final String title;
  final String? hint;

  /// The compared lap first, so the analysed one is drawn on top.
  final List<LapSeries> series;
  final LapViewController controller;
  final String Function(double value) format;

  /// Fills above and below zero instead of drawing plain lines.
  final bool isGap;

  /// For channels that jump, such as the gear.
  final bool stepped;

  /// Fixed limits; without it the visible values set them.
  final (double, double)? range;
  final double height;

  @override
  Widget build(BuildContext context) {
    final TeamColors colors = TeamColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                title,
                style: context.textStyles.bodyMedium.copyWith(
                  color: context.colors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            _Readout(chart: this),
          ],
        ),
        if (hint != null) TeamHint(hint!),
        SizedBox(height: context.layout.s1),
        SizedBox(
          height: height,
          child: LapGestures(
            controller: controller,
            child: RepaintBoundary(
              child: CustomPaint(
                painter: _CurvesPainter(
                  chart: this,
                  grid: context.colors.borderColor,
                  labels: context.textStyles.timestamp.copyWith(
                    color: context.colors.textSecondary,
                    fontFeatures: kTabularFigures,
                  ),
                  lost: colors.lost,
                  gained: colors.gained,
                ),
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: _CursorPainter(
                      controller: controller,
                      color: context.colors.textPrimary,
                    ),
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  double valueAt(LapSeries series, double fraction) => stepped
      ? LapTelemetry.nearest(series.values, fraction)
      : LapTelemetry.at(series.values, fraction);
}

/// The values under the finger, one per lap, next to the title.
class _Readout extends StatelessWidget {
  const _Readout({required this.chart});

  final LapChart chart;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<double?>(
      valueListenable: chart.controller.cursor,
      builder: (BuildContext context, double? point, Widget? _) {
        if (point == null) {
          return const SizedBox.shrink();
        }
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            for (final LapSeries series in chart.series.reversed) ...<Widget>[
              SizedBox(width: context.layout.s3),
              if (!chart.isGap) ...<Widget>[
                LapDot(color: series.color),
                SizedBox(width: context.layout.s1),
              ],
              Text(
                chart.format(chart.valueAt(series, point)),
                style: context.textStyles.bodySmall.copyWith(
                  color: context.colors.textPrimary,
                  fontWeight: FontWeight.w600,
                  fontFeatures: kTabularFigures,
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class LapDot extends StatelessWidget {
  const LapDot({required this.color, this.size = 10, super.key});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}

/// One finger reads values, two fingers zoom. Vertical drags stay with the
/// page.
class LapGestures extends StatefulWidget {
  const LapGestures({required this.controller, required this.child, super.key});

  final LapViewController controller;
  final Widget child;

  @override
  State<LapGestures> createState() => _LapGesturesState();
}

class _LapGesturesState extends State<LapGestures> {
  double _lastScale = 1;

  double _fraction(Offset position) =>
      position.dx / math.max(1, context.size?.width ?? 1);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (TapDownDetails details) =>
          widget.controller.pointAt(_fraction(details.localPosition)),
      onScaleStart: (ScaleStartDetails details) => _lastScale = 1,
      onScaleUpdate: (ScaleUpdateDetails details) {
        final double anchor = _fraction(details.localFocalPoint);
        if (details.pointerCount < 2) {
          widget.controller.pointAt(anchor);
          return;
        }
        widget.controller.zoom(
          factor: details.scale / _lastScale,
          anchor: anchor.clamp(0.0, 1.0),
          shift: _fraction(details.focalPointDelta),
        );
        _lastScale = details.scale;
      },
      child: widget.child,
    );
  }
}

class _CurvesPainter extends CustomPainter {
  _CurvesPainter({
    required this.chart,
    required this.grid,
    required this.labels,
    required this.lost,
    required this.gained,
  }) : super(repaint: chart.controller);

  static const double _labelRoom = 16;

  final LapChart chart;
  final Color grid;
  final TextStyle labels;
  final Color lost;
  final Color gained;

  @override
  void paint(Canvas canvas, Size size) {
    final double start = chart.controller.start;
    final double end = chart.controller.end;
    final int steps = math.max(2, (size.width * 1.5).round());
    final List<Float64List> lines = <Float64List>[
      for (final LapSeries series in chart.series)
        Float64List.fromList(<double>[
          for (int i = 0; i <= steps; i++)
            chart.valueAt(series, start + (end - start) * i / steps),
        ]),
    ];
    final (double low, double high) = chart.range ?? _limits(lines);
    final double span = math.max(high - low, 1e-9);
    // Leaves room for the limits above and below the curves.
    final double inset = chart.range == null ? _labelRoom : 0;
    final double plot = size.height - 2 * inset;
    double y(double value) => inset + plot - (value - low) / span * plot;

    canvas
      ..save()
      ..clipRect(Offset.zero & size);
    final Paint gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (final double at in <double>[0.5, size.height - 0.5]) {
      canvas.drawLine(Offset(0, at), Offset(size.width, at), gridPaint);
    }
    if (low < 0 && high > 0) {
      canvas.drawLine(Offset(0, y(0)), Offset(size.width, y(0)), gridPaint);
    }
    for (final (int index, Float64List line) in lines.indexed) {
      final Path path = Path();
      for (int i = 0; i <= steps; i++) {
        final double dx = size.width * i / steps;
        final double dy = y(line[i]);
        i == 0 ? path.moveTo(dx, dy) : path.lineTo(dx, dy);
      }
      if (chart.isGap) {
        _fillGap(canvas, size, path, y(0));
      }
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeJoin = StrokeJoin.round
          ..color = chart.series[index].color,
      );
    }
    canvas.restore();
    if (chart.range == null) {
      _label(canvas, chart.format(high), const Offset(2, 0));
      _label(canvas, chart.format(low), Offset(2, size.height), up: true);
    }
  }

  void _fillGap(Canvas canvas, Size size, Path line, double zero) {
    final Path area = Path.from(line)
      ..lineTo(size.width, zero)
      ..lineTo(0, zero)
      ..close();
    void fill(Rect clip, Color color) => canvas
      ..save()
      ..clipRect(clip)
      ..drawPath(area, Paint()..color = color.withValues(alpha: 0.35))
      ..restore();
    if (zero > 0) {
      fill(Rect.fromLTRB(0, 0, size.width, zero), lost);
    }
    if (zero < size.height) {
      fill(Rect.fromLTRB(0, zero, size.width, size.height), gained);
    }
  }

  (double, double) _limits(List<Float64List> lines) {
    double low = double.infinity;
    double high = double.negativeInfinity;
    for (final Float64List line in lines) {
      for (final double value in line) {
        low = math.min(low, value);
        high = math.max(high, value);
      }
    }
    if (chart.isGap) {
      low = math.min(low, 0);
      high = math.max(high, 0);
      if (high - low < 0.1) {
        high += 0.05;
        low -= 0.05;
      }
    }
    return (low, math.max(high, low + 1e-3));
  }

  void _label(Canvas canvas, String text, Offset at, {bool up = false}) {
    final TextPainter painter = TextPainter(
      text: TextSpan(text: text, style: labels),
      textDirection: TextDirection.ltr,
    )..layout();
    painter
      ..paint(canvas, up ? at - Offset(0, painter.height) : at)
      ..dispose();
  }

  @override
  bool shouldRepaint(_CurvesPainter old) =>
      old.chart.series != chart.series ||
      old.chart.controller != chart.controller ||
      old.grid != grid ||
      old.labels != labels;
}

class _CursorPainter extends CustomPainter {
  _CursorPainter({required this.controller, required this.color})
    : super(
        repaint: Listenable.merge(<Listenable>[controller, controller.cursor]),
      );

  final LapViewController controller;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final double? point = controller.cursor.value;
    if (point == null) {
      return;
    }
    final double x =
        (point - controller.start) /
        (controller.end - controller.start) *
        size.width;
    canvas.drawLine(
      Offset(x, 0),
      Offset(x, size.height),
      Paint()
        ..color = color
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(_CursorPainter old) =>
      old.controller != controller || old.color != color;
}
