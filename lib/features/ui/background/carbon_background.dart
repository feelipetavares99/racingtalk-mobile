import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:fluxer_app/core/theme/racingtalk_brand.dart';
import 'package:fluxer_app/material_ui.dart';

/// The RacingTalk carbon: a plain diagonal line over the brand's dark colour,
/// as on the sign-in page of the desktop app. Drawn in code, with no photo.
class CarbonBackground extends StatelessWidget {
  const CarbonBackground({this.child, super.key});

  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const RepaintBoundary(
          child: ExcludeSemantics(
            child: CustomPaint(painter: _CarbonPainter()),
          ),
        ),
        if (child != null) Positioned.fill(child: child!),
      ],
    );
  }
}

class _CarbonPainter extends CustomPainter {
  const _CarbonPainter();

  static const double _period = 6;
  static const double _line = 2;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) {
      return;
    }
    final double step = _period / math.sqrt2;
    final Offset start = Offset(0, size.height);
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = ui.Gradient.linear(
          start,
          start + Offset(step, -step),
          const <Color>[
            RacingTalkBrand.carbonWeave,
            RacingTalkBrand.carbonWeave,
            RacingTalkBrand.carbon,
            RacingTalkBrand.carbon,
          ],
          const <double>[0, _line / _period, _line / _period, 1],
          TileMode.repeated,
        ),
    );
  }

  @override
  bool shouldRepaint(covariant _CarbonPainter oldDelegate) => false;
}
