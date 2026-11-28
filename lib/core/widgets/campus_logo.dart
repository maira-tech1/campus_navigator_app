import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// CampusWay mark: map pin holding a graduation cap. Geometry mirrors the
/// launcher icon. [pin] and [cap] are draw progress for animation.
class CampusLogo extends StatelessWidget {
  const CampusLogo({super.key, this.size = 120, this.pin = 1, this.cap = 1});
  final double size;
  final double pin;
  final double cap;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _LogoPainter(pin, cap)),
      );
}

class _LogoPainter extends CustomPainter {
  _LogoPainter(this.pin, this.cap);
  final double pin, cap;
  static const _blue = Color(0xFF2F5A45); // WfColors.primary

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final r = s * 0.25 * 1.3; // head radius
    final c = s / 2;
    final cy = c - r * 0.30 - s * 0.03;
    final tip = cy + r * 1.85;
    final white = Paint()..color = Colors.white;

    canvas.save();
    canvas.translate(c, tip);
    canvas.scale(pin.clamp(0.0, 1.2));
    canvas.translate(-c, -tip);
    final a = math.asin(r / (tip - cy));
    final tx = r * math.cos(a), ty = cy + r * math.sin(a);
    canvas.drawCircle(Offset(c, cy), r, white);
    canvas.drawPath(
        Path()
          ..moveTo(c - tx, ty)
          ..lineTo(c + tx, ty)
          ..lineTo(c, tip)
          ..close(),
        white);
    final hr = r * 0.72;
    canvas.drawCircle(Offset(c, cy), hr, Paint()..color = _blue);

    // cap pops in with its own scale
    canvas.translate(c, cy);
    canvas.scale(cap.clamp(0.0, 1.3));
    Offset p(double x, double y) => Offset(x * hr, y * hr);
    Path poly(List<Offset> o) => Path()..addPolygon(o, true);
    canvas.drawPath(
        poly([p(-.42, .06), p(0, .26), p(.42, .06), p(.42, .42), p(0, .60), p(-.42, .42)]),
        white);
    final board = poly([p(0, -.46), p(.80, -.08), p(0, .30), p(-.80, -.08)]);
    canvas.drawPath(board, white);
    canvas.drawPath(
        board,
        Paint()
          ..color = _blue
          ..style = PaintingStyle.stroke
          ..strokeWidth = hr * 0.03);
    canvas.drawLine(
        p(.80, -.08),
        p(.80, .34),
        Paint()
          ..color = Colors.white
          ..strokeWidth = hr * 0.07);
    canvas.drawCircle(p(.80, .40), hr * 0.07, white);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LogoPainter o) => o.pin != pin || o.cap != cap;
}
