import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:campusnav/core/core.dart';

const _offlineSaved = AppStrings.savedOffline;

/// Create (section == null) or rename a section.
Future<void> showSectionEditorSheet(BuildContext context, {Section? section}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _SectionEditor(section: section),
  );
}

/// Confirms with the real cascade count, then deletes.
Future<void> confirmDeleteSection(
    BuildContext context, WidgetRef ref, Section section) async {
  final count = ref.read(locationCountsProvider)[section.id] ?? 0;
  final ok = await ConfirmDialog.show(
    context,
    title: AppStrings.deleteSectionTitle(section.name),
    message: AppStrings.deleteSectionMessage(count),
    confirmLabel: AppStrings.delete,
  );
  if (!ok || !context.mounted) return;
  final messenger = ScaffoldMessenger.of(context);
  final offline = ref.read(connectedProvider).value == false;
  try {
    final write =
        ref.read(campusRepositoryProvider).deleteSectionCascade(section.id);
    // Offline RTDB writes only complete after reconnect, so do not await then.
    if (offline) {
      write.ignore();
    } else {
      await write;
    }
    HapticFeedback.lightImpact();
    messenger.showSnackBar(
        SnackBar(content: Text(offline ? _offlineSaved : 'Section deleted')));
  } catch (_) {
    messenger.showSnackBar(
        const SnackBar(content: Text(AppStrings.somethingWentWrong)));
  }
}

class _SectionEditor extends ConsumerStatefulWidget {
  const _SectionEditor({this.section});
  final Section? section;

  @override
  ConsumerState<_SectionEditor> createState() => _SectionEditorState();
}

class _SectionEditorState extends ConsumerState<_SectionEditor> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.section?.name);
  late String _iconKey = widget.section?.iconKey ?? 'other';
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  String? _validate(String? v) {
    final name = v?.trim() ?? '';
    if (name.isEmpty) return 'Enter a section name';
    final lower = name.toLowerCase();
    final sections = ref.read(sectionsProvider).value ?? const <Section>[];
    final clash = sections.any((s) =>
        s.id != widget.section?.id && s.name.trim().toLowerCase() == lower);
    return clash ? 'A section with this name already exists.' : null;
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final repo = ref.read(campusRepositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final offline = ref.read(connectedProvider).value == false;
    final existing = widget.section;
    final name = _name.text.trim();
    try {
      final write = existing == null
          ? repo.createSection(name: name, iconKey: _iconKey)
          : repo.updateSection(
              existing.copyWith(name: name, iconKey: _iconKey));
      // Offline RTDB writes only complete after reconnect, so do not await then.
      if (offline) {
        write.ignore();
      } else {
        await write;
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      messenger.showSnackBar(
          const SnackBar(content: Text(AppStrings.somethingWentWrong)));
      return;
    }
    HapticFeedback.lightImpact();
    if (mounted) navigator.pop();
    messenger.showSnackBar(SnackBar(
        content: Text(offline
            ? _offlineSaved
            : existing == null
                ? 'Section created'
                : 'Section renamed')));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isNew = widget.section == null;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(WfSpace.gutter, WfSpace.sm, WfSpace.gutter,
          WfSpace.gutter + MediaQuery.viewInsetsOf(context).bottom),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(isNew ? 'New section' : 'Rename section',
                style: theme.textTheme.titleLarge),
            const SizedBox(height: WfSpace.lg),
            TextFormField(
              controller: _name,
              autofocus: true,
              maxLength: 40,
              maxLengthEnforcement: MaxLengthEnforcement.enforced,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(labelText: 'Section name'),
              validator: _validate,
              onFieldSubmitted: (_) => _save(),
            ),
            const SizedBox(height: WfSpace.md),
            Text('Icon', style: theme.textTheme.titleMedium),
            const SizedBox(height: WfSpace.sm),
            Wrap(
              spacing: WfSpace.sm,
              runSpacing: WfSpace.sm,
              children: [
                for (final key in SectionStyle.iconKeys)
                  _IconTile(
                    iconKey: key,
                    selected: key == _iconKey,
                    onTap: () => setState(() => _iconKey = key),
                  ),
              ],
            ),
            const SizedBox(height: WfSpace.xl),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text(AppStrings.save),
            ),
          ],
        ),
      ),
    );
  }
}

class _IconTile extends StatelessWidget {
  const _IconTile(
      {required this.iconKey, required this.selected, required this.onTap});
  final String iconKey;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = SectionStyle.of(iconKey);
    final label = AppStrings.sectionLabel(iconKey);
    return Semantics(
      selected: selected,
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(WfRadius.md),
        child: Container(
          width: 88,
          constraints: const BoxConstraints(minHeight: WfSize.touch),
          padding: const EdgeInsets.all(WfSpace.sm),
          decoration: BoxDecoration(
            color: style.bg(context),
            borderRadius: BorderRadius.circular(WfRadius.md),
            border: Border.all(
              color: selected ? theme.colorScheme.primary : Colors.transparent,
              width: 2,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(style.icon, color: style.fg(context)),
                  if (selected)
                    Positioned(
                      right: -10,
                      top: -6,
                      child: Icon(Icons.check_circle_rounded,
                          size: WfSize.iconSm,
                          color: theme.colorScheme.primary),
                    ),
                ],
              ),
              const SizedBox(height: WfSpace.xs),
              Text(label,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: style.fg(context))),
            ],
          ),
        ),
      ),
    );
  }
}
