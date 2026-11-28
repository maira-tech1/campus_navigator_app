import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../config/app_strings.dart';
import '../data/core_providers.dart';
import '../design/tokens.dart';

/// 36 dp warning strip shown only while the database reports disconnected.
class OfflineBanner extends ConsumerWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final offline = ref.watch(connectedProvider).value == false;
    final textStyle = Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w600,
        );

    return AnimatedSize(
      duration: WfMotion.of(context, WfMotion.base),
      curve: WfMotion.enterCurve,
      alignment: Alignment.topCenter,
      child: offline
          ? Semantics(
              liveRegion: true,
              child: Container(
                width: double.infinity,
                constraints: const BoxConstraints(minHeight: 36),
                color: WfColors.warning,
                padding: const EdgeInsets.symmetric(horizontal: WfSpace.gutter, vertical: 6),
                child: Row(
                  children: [
                    const Icon(Icons.wifi_off_rounded, size: WfSize.iconSm, color: Colors.white),
                    const SizedBox(width: WfSpace.sm),
                    Expanded(
                      child: Text(
                        AppStrings.offline,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textStyle,
                      ),
                    ),
                  ],
                ),
              ),
            )
          : const SizedBox(width: double.infinity),
    );
  }
}
