import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/app_strings.dart';
import '../../core/design/tokens.dart';
import 'app_prefs.dart';
import 'visitor_session.dart';

// TODO(strings): move to AppStrings.
const _nameLabel = 'Your name';
const _nameTooShort = 'Enter at least 2 characters';
const _minName = 2;
const _maxName = 40;

/// Visitor name step (`/visitor/welcome`, contract section 4 "Modes").
class VisitorNameScreen extends ConsumerStatefulWidget {
  const VisitorNameScreen({super.key});

  @override
  ConsumerState<VisitorNameScreen> createState() => _VisitorNameScreenState();
}

class _VisitorNameScreenState extends ConsumerState<VisitorNameScreen> {
  late final TextEditingController _name = TextEditingController(
    text: ref.read(visitorSessionProvider.notifier).savedName,
  );

  /// Becomes true on the first invalid submit; errors then update live.
  final _attempted = ValueNotifier<bool>(false);

  @override
  void dispose() {
    _name.dispose();
    _attempted.dispose();
    super.dispose();
  }

  static bool _isValid(String v) => v.trim().length >= _minName;

  void _submit() {
    if (!_isValid(_name.text)) {
      _attempted.value = true;
      return;
    }
    _enter(_name.text);
  }

  void _enter(String name) {
    ref.read(visitorSessionProvider.notifier).start(name); // not awaited
    AppMode.visitor.save(ref.read(sharedPreferencesProvider));
    context.go('/visitor');
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          onPressed: () => context.go('/'),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  WfSpace.gutter,
                  WfSpace.sm,
                  WfSpace.gutter,
                  WfSpace.lg,
                ),
                children: [
                  Text(AppStrings.askName, style: text.headlineSmall),
                  const SizedBox(height: WfSpace.xl),
                  TextField(
                    controller: _name,
                    autofocus: true,
                    maxLength: _maxName,
                    textCapitalization: TextCapitalization.words,
                    autofillHints: const [AutofillHints.name],
                    keyboardType: TextInputType.name,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _submit(),
                    decoration: const InputDecoration(
                      labelText: _nameLabel,
                      helperText: AppStrings.nameHelper,
                      helperMaxLines: 2,
                    ),
                  ),
                  _NameError(controller: _name, attempted: _attempted),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                WfSpace.gutter,
                WfSpace.sm,
                WfSpace.gutter,
                WfSpace.lg,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  FilledButton(
                    onPressed: _submit,
                    child: const Text(AppStrings.continueLabel),
                  ),
                  const SizedBox(height: WfSpace.sm),
                  TextButton(
                    onPressed: () => _enter(AppStrings.guest),
                    child: const Text(AppStrings.continueAsGuest),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The only part that rebuilds while typing.
class _NameError extends StatelessWidget {
  const _NameError({required this.controller, required this.attempted});

  final TextEditingController controller;
  final ValueNotifier<bool> attempted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([controller, attempted]),
      builder: (context, _) {
        final show =
            attempted.value &&
            !_VisitorNameScreenState._isValid(controller.text);
        return AnimatedSize(
          duration: WfMotion.of(context, WfMotion.base),
          curve: WfMotion.enterCurve,
          alignment: Alignment.topLeft,
          child: show
              ? Semantics(
                  liveRegion: true,
                  child: Padding(
                    padding: const EdgeInsets.only(top: WfSpace.sm),
                    child: Row(
                      children: [
                        Icon(
                          Icons.error_outline_rounded,
                          size: WfSize.iconSm,
                          color: theme.colorScheme.error,
                        ),
                        const SizedBox(width: WfSpace.xs),
                        Expanded(
                          child: Text(
                            _nameTooShort,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.error,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : const SizedBox(width: double.infinity),
        );
      },
    );
  }
}
