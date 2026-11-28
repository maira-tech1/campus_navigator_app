import 'package:material_ui/material_ui.dart';

import '../design/tokens.dart';

/// Loading placeholder shaped like a list of [LocationTile]s.
class SkeletonList extends StatelessWidget {
  const SkeletonList(this.count, {super.key});

  final int count;

  @override
  Widget build(BuildContext context) {
    return _Pulse(
      child: ListView.builder(
        physics: const NeverScrollableScrollPhysics(),
        itemCount: count,
        itemBuilder: (context, i) => const _SkeletonTile(),
      ),
    );
  }
}

/// Loading placeholder shaped like a grid of [SectionCard]s.
class SkeletonGrid extends StatelessWidget {
  const SkeletonGrid(
    this.count, {
    super.key,
    this.crossAxisCount = 2,
    this.childAspectRatio = 1.1,
  });

  final int count;
  final int crossAxisCount;
  final double childAspectRatio;

  @override
  Widget build(BuildContext context) {
    return _Pulse(
      child: GridView.builder(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(WfSpace.gutter),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: crossAxisCount,
          mainAxisSpacing: WfSpace.md,
          crossAxisSpacing: WfSpace.md,
          childAspectRatio: childAspectRatio,
        ),
        itemCount: count,
        itemBuilder: (context, i) => const _SkeletonCard(),
      ),
    );
  }
}

/// One AnimationController per skeleton: opacity 0.5 <-> 1.0 over 1.2 s.
/// Static (full opacity) when the OS asks for reduced motion.
class _Pulse extends StatefulWidget {
  const _Pulse({required this.child});

  final Widget child;

  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600), // one direction; full cycle 1.2 s
    lowerBound: 0.5,
    upperBound: 1.0,
    value: 1.0,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _c
        ..stop()
        ..value = 1.0;
    } else if (!_c.isAnimating) {
      _c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: FadeTransition(opacity: _c, child: widget.child),
    );
  }
}

class _Block extends StatelessWidget {
  const _Block({this.width, required this.height, this.radius = WfRadius.sm});

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

class _SkeletonTile extends StatelessWidget {
  const _SkeletonTile();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 72,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: WfSpace.gutter, vertical: WfSpace.md),
        child: Row(
          children: [
            const _Block(width: WfSize.thumb, height: WfSize.thumb, radius: WfRadius.md),
            const SizedBox(width: WfSpace.md),
            Expanded(
              child: LayoutBuilder(
                builder: (context, c) => Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Block(width: c.maxWidth * 0.6, height: 14),
                    const SizedBox(height: WfSpace.sm),
                    _Block(width: c.maxWidth * 0.4, height: 12),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SkeletonCard extends StatelessWidget {
  const _SkeletonCard();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(WfSpace.lg),
        child: LayoutBuilder(
          builder: (context, c) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _Block(width: WfSize.iconTile, height: WfSize.iconTile, radius: WfRadius.md),
              const Spacer(),
              _Block(width: c.maxWidth * 0.8, height: 14),
              const SizedBox(height: WfSpace.sm),
              _Block(width: c.maxWidth * 0.5, height: 12),
            ],
          ),
        ),
      ),
    );
  }
}
