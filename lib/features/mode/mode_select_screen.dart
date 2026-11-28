import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../../core/config/app_strings.dart';
import '../../core/design/tokens.dart';
import '../../core/widgets/campus_logo.dart';
import 'app_prefs.dart';

// Intro timeline (contract 9.7), in ms: route 0-900, text 900-1180,
// cards 1180-1460 and 1240-1520. Total stays under 1.6 s.
const _introMs = 1520;
const _rise = 12.0;
const _maxIllustration = 280.0;

Interval _span(int startMs, int endMs, Curve curve) =>
    Interval(startMs / _introMs, endMs / _introMs, curve: curve);

/// Welcome / mode select (`/`, contract section 4 "Modes").
class ModeSelectScreen extends ConsumerStatefulWidget {
  const ModeSelectScreen({super.key});

  @override
  ConsumerState<ModeSelectScreen> createState() => _ModeSelectScreenState();
}

class _ModeSelectScreenState extends ConsumerState<ModeSelectScreen>
    with SingleTickerProviderStateMixin {
  late final _intro = AnimationController(
      vsync: this, duration: const Duration(milliseconds: _introMs));
  late final _route = CurvedAnimation(
      parent: _intro, curve: _span(0, 900, Curves.easeInOutCubic));
  late final _text = CurvedAnimation(
      parent: _intro, curve: _span(900, 1180, WfMotion.enterCurve));
  late final _visitorCard = CurvedAnimation(
      parent: _intro, curve: _span(1180, 1460, WfMotion.enterCurve));
  late final _adminCard = CurvedAnimation(
      parent: _intro, curve: _span(1240, _introMs, WfMotion.enterCurve));
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final prefs = ref.read(sharedPreferencesProvider);
    final seen = prefs.getBool(PrefKeys.introSeen) ?? false;
    if (seen || MediaQuery.disableAnimationsOf(context)) {
      _intro.value = 1; // final frame, instantly
    } else {
      _intro.forward();
      prefs.setBool(PrefKeys.introSeen, true).ignore();
    }
  }

  @override
  void dispose() {
    for (final a in [_route, _text, _visitorCard, _adminCard]) {
      a.dispose();
    }
    _intro.dispose();
    super.dispose();
  }

  void _choose(AppMode mode) {
    mode.save(ref.read(sharedPreferencesProvider));
    context.go(mode.entryPath);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final illustrationHeight =
        math.min(MediaQuery.sizeOf(context).height * 0.4, _maxIllustration);
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
              WfSpace.gutter, WfSpace.lg, WfSpace.gutter, WfSpace.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: illustrationHeight,
                child: RouteIntroIllustration(progress: _route),
              ),
              const SizedBox(height: WfSpace.xl),
              _Reveal(
                animation: _text,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                              color: scheme.primary,
                              borderRadius: BorderRadius.circular(WfRadius.md)),
                          child: const CampusLogo(size: 44),
                        ),
                        const SizedBox(width: WfSpace.md),
                        Expanded(
                          child: Text(AppStrings.appName,
                              style: text.titleLarge,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis),
                        ),
                      ],
                    ),
                    const SizedBox(height: WfSpace.lg),
                    Text(AppStrings.welcomeTitle, style: text.headlineSmall),
                    const SizedBox(height: WfSpace.sm),
                    Text(AppConfig.campusName,
                        style: text.bodyMedium
                            ?.copyWith(color: scheme.onSurfaceVariant)),
                    const SizedBox(height: WfSpace.lg),
                    const Wrap(
                      spacing: WfSpace.sm,
                      runSpacing: WfSpace.sm,
                      children: [
                        _Feature(Icons.search_rounded, AppStrings.featureSearch),
                        _Feature(Icons.directions_walk_rounded, AppStrings.featureRoutes),
                        _Feature(Icons.cloud_off_rounded, AppStrings.featureOffline),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: WfSpace.xl),
              _Reveal(
                animation: _visitorCard,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(AppStrings.modeQuestion, style: text.titleMedium),
                    const SizedBox(height: WfSpace.md),
                    _ModeCard(
                      icon: Icons.explore_rounded,
                      title: AppStrings.iAmVisitor,
                      subtitle: AppStrings.iAmVisitorDesc,
                      onTap: () => _choose(AppMode.visitor),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: WfSpace.md),
              _Reveal(
                animation: _adminCard,
                child: _ModeCard(
                  icon: Icons.admin_panel_settings_rounded,
                  title: AppStrings.iAmAdmin,
                  subtitle: AppStrings.iAmAdminDesc,
                  onTap: () => _choose(AppMode.admin),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One purpose point on the welcome screen: icon + short label in a pill.
class _Feature extends StatelessWidget {
  const _Feature(this.icon, this.label);
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: WfSpace.md, vertical: WfSpace.sm),
      decoration: BoxDecoration(
          color: scheme.primaryContainer,
          borderRadius: BorderRadius.circular(WfRadius.pill)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: WfSize.iconSm, color: scheme.onPrimaryContainer),
        const SizedBox(width: WfSpace.xs + 2),
        Text(label,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                fontSize: 13, color: scheme.onPrimaryContainer)),
      ]),
    );
  }
}

/// Fades in and rises [_rise] dp; only this subtree listens to the ticker.
class _Reveal extends StatelessWidget {
  const _Reveal({required this.animation, required this.child});

  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: animation,
      child: AnimatedBuilder(
        animation: animation,
        builder: (_, child) => Transform.translate(
          offset: Offset(0, _rise * (1 - animation.value)),
          child: child,
        ),
        child: child,
      ),
    );
  }
}

/// Decorative intro: a dashed route drawing itself across a tiny campus
/// from a start dot to the destination pin. Pure shapes; repaints only.
class RouteIntroIllustration extends StatelessWidget {
  const RouteIntroIllustration({super.key, required this.progress});

  /// 0 = nothing drawn, 1 = full route and pin.
  final Animation<double> progress;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: _RoutePainter(
            progress: progress,
            panel: scheme.surfaceContainerHighest,
            block: scheme.outlineVariant,
            route: scheme.primary,
            ring: scheme.surface,
          ),
        ),
      ),
    );
  }
}

class _RoutePainter extends CustomPainter {
  _RoutePainter({
    required this.progress,
    required this.panel,
    required this.block,
    required this.route,
    required this.ring,
  }) : super(repaint: progress);

  final Animation<double> progress;
  final Color panel, block, route, ring;

  // Layout in unit space (0..1 of the panel).
  static const _blocks = [
    Rect.fromLTRB(0.06, 0.10, 0.40, 0.36),
    Rect.fromLTRB(0.48, 0.08, 0.62, 0.36),
    Rect.fromLTRB(0.24, 0.60, 0.58, 0.90),
    Rect.fromLTRB(0.76, 0.36, 0.94, 0.88),
  ];
  static const _waypoints = [
    Offset(0.14, 0.84),
    Offset(0.14, 0.48),
    Offset(0.69, 0.48),
    Offset(0.69, 0.22),
    Offset(0.85, 0.22),
  ];
  static const _dash = 10.0, _gap = 7.0, _corner = 18.0;

  @override
  void paint(Canvas canvas, Size size) {
    Offset at(Offset u) => Offset(u.dx * size.width, u.dy * size.height);
    final t = progress.value;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Offset.zero & size, const Radius.circular(WfRadius.xl)),
      Paint()..color = panel,
    );

    final blockPaint = Paint()..color = block.withValues(alpha: 0.7);
    for (final b in _blocks) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromPoints(at(b.topLeft), at(b.bottomRight)),
            const Radius.circular(WfRadius.md)),
        blockPaint,
      );
    }

    final points = [for (final w in _waypoints) at(w)];
    final metric = _roundedPolyline(points).computeMetrics().first;
    final drawn = metric.length * t;
    final dashPaint = Paint()
      ..color = route
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    for (var d = 0.0; d < drawn; d += _dash + _gap) {
      canvas.drawPath(
          metric.extractPath(d, math.min(d + _dash, drawn)), dashPaint);
    }

    final ringPaint = Paint()..color = ring;
    canvas
      ..drawCircle(points.first, 9, ringPaint)
      ..drawCircle(points.first, 6.5, Paint()..color = WfColors.start);

    // Pin settles in over the last 15% of the draw.
    final pinT = ((t - 0.85) / 0.15).clamp(0.0, 1.0);
    if (pinT > 0) _paintPin(canvas, points.last, pinT, ringPaint);
  }

  /// Polyline with softened corners so the route reads as a walkway.
  static Path _roundedPolyline(List<Offset> p) {
    final path = Path()..moveTo(p.first.dx, p.first.dy);
    for (var i = 1; i < p.length - 1; i++) {
      final inDir = p[i] - p[i - 1], outDir = p[i + 1] - p[i];
      final r =
          math.min(_corner, math.min(inDir.distance, outDir.distance) / 2);
      final a = p[i] - inDir / inDir.distance * r;
      final b = p[i] + outDir / outDir.distance * r;
      path
        ..lineTo(a.dx, a.dy)
        ..quadraticBezierTo(p[i].dx, p[i].dy, b.dx, b.dy);
    }
    return path..lineTo(p.last.dx, p.last.dy);
  }

  /// Teardrop pin whose tip sits on [tip]; grows from the tip.
  static void _paintPin(Canvas canvas, Offset tip, double t, Paint ring) {
    const head = 11.0, height = 30.0;
    const center = Offset(0, -height + head);
    final pin = Path()
      ..moveTo(0, 0)
      ..lineTo(-head * 0.72, center.dy + head * 0.7)
      ..arcTo(Rect.fromCircle(center: center, radius: head), math.pi * 0.75,
          math.pi * 1.5, false)
      ..close();
    canvas
      ..save()
      ..translate(tip.dx, tip.dy)
      ..scale(t)
      ..drawPath(pin, Paint()..color = WfColors.destination)
      ..drawCircle(center, head * 0.4, ring)
      ..restore();
  }

  @override
  bool shouldRepaint(_RoutePainter old) =>
      old.progress != progress ||
      old.panel != panel ||
      old.block != block ||
      old.route != route ||
      old.ring != ring;
}

class _ModeCard extends StatefulWidget {
  const _ModeCard(
      {required this.icon,
      required this.title,
      required this.subtitle,
      required this.onTap});

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  State<_ModeCard> createState() => _ModeCardState();
}

class _ModeCardState extends State<_ModeCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return AnimatedScale(
      scale: _pressed ? 0.98 : 1,
      duration: WfMotion.of(context, WfMotion.press),
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: widget.onTap,
          onHighlightChanged: (v) => setState(() => _pressed = v),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 96),
            child: Padding(
              padding: const EdgeInsets.all(WfSpace.lg),
              child: Row(
                children: [
                  Container(
                    width: WfSize.iconTile,
                    height: WfSize.iconTile,
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(WfRadius.md),
                    ),
                    child: Icon(widget.icon, color: scheme.onPrimaryContainer),
                  ),
                  const SizedBox(width: WfSpace.lg),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(widget.title,
                            style: text.titleMedium,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                        const SizedBox(height: WfSpace.xs),
                        Text(widget.subtitle,
                            style: text.bodyMedium
                                ?.copyWith(color: scheme.onSurfaceVariant),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded,
                      color: scheme.onSurfaceVariant),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
