import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../config/app_strings.dart';
import 'campus_logo.dart';

/// Animated launch screen shown over the app once, then faded away.
/// Pin drops and bounces, cap pops, name and tagline rise in.
class SplashOverlay extends StatefulWidget {
  const SplashOverlay({super.key, required this.child});
  final Widget child;

  @override
  State<SplashOverlay> createState() => _SplashOverlayState();
}

class _SplashOverlayState extends State<SplashOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2200));
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _c.forward().whenComplete(() {
      if (mounted) setState(() => _done = true);
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Animation<double> _seg(double a, double b, Curve k) =>
      CurvedAnimation(parent: _c, curve: Interval(a, b, curve: k));

  @override
  Widget build(BuildContext context) {
    if (_done || MediaQuery.of(context).disableAnimations) return widget.child;
    final drop = _seg(0.0, 0.32, Curves.easeOutBack);
    final cap = _seg(0.26, 0.50, Curves.elasticOut);
    final name = _seg(0.46, 0.66, Curves.easeOutCubic);
    final tag = _seg(0.58, 0.78, Curves.easeOut);
    final out = _seg(0.88, 1.0, Curves.easeIn);

    return Stack(children: [
      widget.child,
      Positioned.fill(
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, _) => IgnorePointer(
            child: Opacity(
              opacity: 1 - out.value,
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF2F5A45), Color(0xFF3F7559)],
                  ),
                ),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Transform.translate(
                        offset: Offset(0, -80 * (1 - drop.value)),
                        child: Opacity(
                          opacity: drop.value.clamp(0.0, 1.0),
                          child: CampusLogo(
                              size: 170, pin: drop.value, cap: cap.value),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Opacity(
                        opacity: name.value,
                        child: Transform.translate(
                          offset: Offset(0, 16 * (1 - name.value)),
                          child: Text(AppStrings.appName,
                              style: GoogleFonts.montserrat(
                                  color: Colors.white,
                                  fontSize: 34,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.5,
                                  decoration: TextDecoration.none)),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Opacity(
                        opacity: tag.value,
                        child: Text(AppStrings.tagline,
                            style: GoogleFonts.montserrat(
                                color: Color(0xCCFFFFFF),
                                fontSize: 15,
                                decoration: TextDecoration.none)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ]);
  }
}
