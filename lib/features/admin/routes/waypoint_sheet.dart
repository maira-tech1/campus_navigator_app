import 'package:campusnav/core/core.dart';
import 'package:material_ui/material_ui.dart';

/// What the user did in the waypoint sheet.
sealed class WaypointSheetResult {
  const WaypointSheetResult();
}

/// Note saved; `null` clears the note.
final class WaypointNoteSaved extends WaypointSheetResult {
  const WaypointNoteSaved(this.note);
  final String? note;
}

final class WaypointDeleted extends WaypointSheetResult {
  const WaypointDeleted();
}

final class WaypointCancelled extends WaypointSheetResult {
  const WaypointCancelled();
}

/// Edit the note of point [index] (0 = start) or delete it.
Future<WaypointSheetResult> showWaypointSheet(
  BuildContext context, {
  required int index,
  String? note,
}) async {
  final result = await showModalBottomSheet<WaypointSheetResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _WaypointSheet(index: index, note: note),
  );
  return result ?? const WaypointCancelled();
}

class _WaypointSheet extends StatefulWidget {
  const _WaypointSheet({required this.index, this.note});
  final int index;
  final String? note;

  @override
  State<_WaypointSheet> createState() => _WaypointSheetState();
}

class _WaypointSheetState extends State<_WaypointSheet> {
  late final _note = TextEditingController(text: widget.note);

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _save() {
    final text = _note.text.trim();
    Navigator.of(context).pop(WaypointNoteSaved(text.isEmpty ? null : text));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final danger = theme.colorScheme.error;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        WfSpace.gutter,
        0,
        WfSpace.gutter,
        WfSpace.lg + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.index == 0 ? AppStrings.startPoint : 'Point ${widget.index}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: WfSpace.lg),
          TextField(
            controller: _note,
            maxLength: 120,
            minLines: 1,
            maxLines: 3,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _save(),
            decoration: const InputDecoration(
              labelText: 'Note',
              hintText: 'e.g. Take the stairs to the 2nd floor',
            ),
          ),
          const SizedBox(height: WfSpace.lg),
          FilledButton(
            onPressed: _save,
            child: const Text(AppStrings.save, maxLines: 1),
          ),
          const SizedBox(height: WfSpace.sm),
          TextButton.icon(
            style: TextButton.styleFrom(
              foregroundColor: danger,
              minimumSize: const Size.fromHeight(WfSize.touch),
            ),
            onPressed: () => Navigator.of(context).pop(const WaypointDeleted()),
            icon: const Icon(Icons.delete_rounded),
            label: const Text(
              'Delete point',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
