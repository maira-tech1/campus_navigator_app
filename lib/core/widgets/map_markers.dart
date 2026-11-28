import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../design/tokens.dart';

// Use each marker's `size` for the flutter_map `Marker(width:, height:)`.

final _softShadow = [
  BoxShadow(
    color: WfColors.ink.withValues(alpha: 0.25),
    blurRadius: 6,
    offset: const Offset(0, 2),
  ),
];

/// Destination: 44 dp terracotta circle, white place icon, white 3 dp ring.
/// Terracotta is reserved for the destination and its route.
class DestinationPin extends StatelessWidget {
  const DestinationPin({super.key});

  static const double size = 44;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: WfColors.destination,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: _softShadow,
      ),
      child: const Icon(Icons.place_rounded, size: 22, color: Colors.white),
    );
  }
}

/// Route start: 20 dp forest-green dot with a 3 dp white ring.
class StartPin extends StatelessWidget {
  const StartPin({super.key});

  static const double size = 20;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: WfColors.primary,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: _softShadow,
      ),
    );
  }
}

/// User position: 18 dp blue dot, white ring, 44 dp 15 % halo and an
/// optional heading wedge ([heading] in degrees clockwise from north).
class UserDot extends StatelessWidget {
  const UserDot(this.heading, {super.key});

  final double? heading;

  static const double size = 44;

  @override
  Widget build(BuildContext context) {
    const primary = WfColors.start; // "you are here" blue
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _HaloPainter(color: primary, heading: heading),
        child: Center(
          child: Container(
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              color: primary,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2.5),
              boxShadow: _softShadow,
            ),
          ),
        ),
      ),
    );
  }
}

class _HaloPainter extends CustomPainter {
  const _HaloPainter({required this.color, required this.heading});

  final Color color;
  final double? heading;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;
    canvas.drawCircle(center, radius, Paint()..color = color.withValues(alpha: 0.15));

    final h = heading;
    if (h == null || h.isNaN) return;
    const sweep = 60 * math.pi / 180;
    // Canvas angle 0 points east and grows clockwise; heading 0 is north.
    final start = (h - 90) * math.pi / 180 - sweep / 2;
    final wedge = Path()
      ..moveTo(center.dx, center.dy)
      ..arcTo(Rect.fromCircle(center: center, radius: radius), start, sweep, false)
      ..close();
    canvas.drawPath(wedge, Paint()..color = color.withValues(alpha: 0.35));
  }

  @override
  bool shouldRepaint(_HaloPainter old) => old.color != color || old.heading != heading;
}

/// Numbered route waypoint: 24 dp surface circle with primary ring and number.
/// [index] is shown as given (pass a 1-based number).
class WaypointMarker extends StatelessWidget {
  const WaypointMarker(this.index, {super.key});

  final int index;

  static const double size = 24;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: scheme.surface,
        shape: BoxShape.circle,
        border: Border.all(color: scheme.primary, width: 2),
        boxShadow: _softShadow,
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Padding(
          padding: const EdgeInsets.all(2),
          child: Text(
            '$index',
            maxLines: 1,
            textScaler: TextScaler.noScaling,
            style: theme.textTheme.labelSmall?.copyWith(
              color: scheme.primary,
              letterSpacing: 0,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ),
    );
  }
}
