import 'package:cached_network_image/cached_network_image.dart';
import 'package:campusnav/core/core.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../shared/location_access.dart';
import 'cloudinary_uploader.dart';

const _tabular = [FontFeature.tabularFigures()];

/// Create (no [locationId]) or edit a location (Task A5).
class LocationFormScreen extends ConsumerStatefulWidget {
  const LocationFormScreen({super.key, this.locationId, this.initialSectionId});

  final String? locationId;
  final String? initialSectionId;

  @override
  ConsumerState<LocationFormScreen> createState() => _LocationFormScreenState();
}

class _LocationFormScreenState extends ConsumerState<LocationFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _positionKey = GlobalKey();
  final _name = TextEditingController();
  final _building = TextEditingController();
  final _floor = TextEditingController();
  final _room = TextEditingController();
  final _person = TextEditingController();
  final _description = TextEditingController();

  late String? _sectionId = widget.initialSectionId;
  LatLng? _point;
  String? _imageUrl;
  bool _loaded = false;
  bool _dirty = false;
  bool _uploading = false;
  bool _uploadFailed = false;
  bool _saving = false;
  bool _locating = false;
  bool _positionError = false;

  /// Set when "Use my location" is refused: denied or deniedForever.
  LocationAccess? _permission;

  bool get _isEdit => widget.locationId != null;

  @override
  void dispose() {
    for (final c in [_name, _building, _floor, _room, _person, _description]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Fills the draft once, so later stream updates never clobber edits.
  void _fill(CampusLocation l) {
    _loaded = true;
    _sectionId = l.sectionId;
    _name.text = l.name;
    _building.text = l.building;
    _floor.text = l.floor ?? '';
    _room.text = l.room ?? '';
    _person.text = l.personName ?? '';
    _description.text = l.description ?? '';
    _point = l.point;
    _imageUrl = l.imageUrl;
  }

  void _markDirty() {
    if (!_dirty) setState(() => _dirty = true);
  }

  void _snack(String text, {SnackBarAction? action}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text), action: action));
  }

  bool get _offline => ref.read(connectedProvider).value == false;

  // ----------------------------------------------------------------- photo

  Future<void> _pickPhoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_rounded),
              title: const Text('Take photo'),
              onTap: () => Navigator.of(sheetContext).pop(ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_rounded),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.of(sheetContext).pop(ImageSource.gallery),
            ),
            const SizedBox(height: WfSpace.sm),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;

    XFile? file;
    try {
      file = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1600,
        imageQuality: 75,
      );
    } catch (_) {
      if (mounted) _snack('Could not open the camera or gallery.');
      return;
    }
    if (file == null || !mounted) return;

    setState(() {
      _uploading = true;
      _uploadFailed = false;
    });
    try {
      final url = await const CloudinaryUploader().upload(file);
      if (!mounted) return;
      setState(() {
        _imageUrl = url;
        _dirty = true;
      });
    } catch (_) {
      if (mounted) setState(() => _uploadFailed = true);
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  void _removePhoto() => setState(() {
    _imageUrl = null;
    _uploadFailed = false;
    _dirty = true;
  });

  // -------------------------------------------------------------- position

  void _setPoint(LatLng p) => setState(() {
    _point = p;
    _dirty = true;
    _positionError = false;
  });

  Future<void> _pickOnMap() async {
    final picked = await context.push<LatLng>(
      '/admin/pick-location',
      extra: _point,
    );
    if (picked != null && mounted) _setPoint(picked);
  }

  Future<void> _useMyLocation() async {
    setState(() {
      _locating = true;
      _permission = null;
    });
    final access = await ensureLocationAccess();
    final p = access == LocationAccess.granted ? await currentLatLng() : null;
    if (!mounted) return;
    setState(() {
      _locating = false;
      if (access == LocationAccess.denied ||
          access == LocationAccess.deniedForever) {
        _permission = access;
      }
    });
    if (access == LocationAccess.serviceOff) {
      _snack(
        'Turn on location services',
        action: SnackBarAction(
          label: 'Settings',
          onPressed: Geolocator.openLocationSettings,
        ),
      );
    } else if (access == LocationAccess.granted) {
      if (p == null) {
        _snack('Could not get your position. Try again or pick on map.');
      } else {
        _setPoint(p);
      }
    }
  }

  // ------------------------------------------------------------ save/delete

  String? _opt(TextEditingController c) {
    final t = c.text.trim();
    return t.isEmpty ? null : t;
  }

  Future<void> _save() async {
    final formOk = _formKey.currentState!.validate();
    final point = _point;
    if (point == null) {
      setState(() => _positionError = true);
      final target = _positionKey.currentContext;
      if (target != null) {
        Scrollable.ensureVisible(
          target,
          duration: WfMotion.of(context, WfMotion.base),
          curve: WfMotion.enterCurve,
        );
      }
    }
    if (!formOk || point == null) return;

    final location = CampusLocation(
      id: widget.locationId ?? '',
      sectionId: _sectionId!,
      name: _name.text.trim(),
      building: _building.text.trim(),
      floor: _opt(_floor),
      room: _opt(_room),
      personName: _opt(_person),
      description: _opt(_description),
      lat: point.latitude,
      lng: point.longitude,
      imageUrl: _imageUrl,
    );

    // Capture before popping: this context is gone after pop.
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    final offline = _offline;
    final repo = ref.read(campusRepositoryProvider);
    final createdId = _isEdit ? null : repo.newLocationId();
    final write = repo.saveLocation(location, newId: createdId);

    String? id = widget.locationId ?? createdId;
    if (offline) {
      // RTDB futures resolve only on server ack; the write stays queued locally.
      write.ignore();
    } else {
      setState(() => _saving = true);
      try {
        id = await write;
      } catch (_) {
        if (!mounted) return;
        setState(() => _saving = false);
        _snack('Could not save. Try again.');
        return;
      }
      if (!mounted) return;
    }

    HapticFeedback.lightImpact();
    router.pop();
    final newId = _isEdit ? null : id;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            offline ? AppStrings.savedOffline : 'Location saved',
          ),
          persist: false,
          action: newId == null
              ? null
              : SnackBarAction(
                  label: 'Add route',
                  onPressed: () => router.push('/admin/locations/$newId/route'),
                ),
        ),
      );
  }

  Future<void> _delete(CampusLocation l) async {
    final ok = await ConfirmDialog.show(
      context,
      title: AppStrings.deleteLocationTitle(l.name),
      message: AppStrings.deleteLocationMessage,
      confirmLabel: AppStrings.delete,
    );
    if (!ok || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    final write = ref.read(campusRepositoryProvider).deleteLocation(l.id);
    if (_offline) {
      write.ignore();
    } else {
      try {
        await write;
      } catch (_) {
        if (mounted) _snack('Could not delete. Try again.');
        return;
      }
      if (!mounted) return;
    }
    HapticFeedback.lightImpact();
    router.pop();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Location deleted')));
  }

  Future<void> _confirmDiscard() async {
    final ok = await ConfirmDialog.show(
      context,
      title: AppStrings.discardChangesTitle,
      message: 'Your changes to this location will be lost.',
      confirmLabel: AppStrings.discard,
    );
    if (ok && mounted) context.pop();
  }

  // ----------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    final id = widget.locationId;
    final locationsAsync = _isEdit ? ref.watch(locationsProvider) : null;
    final existing = id == null ? null : ref.watch(locationByIdProvider(id));
    if (existing != null && !_loaded) _fill(existing);
    final removed =
        locationsAsync != null && locationsAsync.hasValue && existing == null;
    final sectionsAsync = ref.watch(sectionsProvider);

    Widget body;
    var showForm = false;
    if (removed) {
      body = EmptyState(
        Icons.wrong_location_rounded,
        AppStrings.locationRemoved,
        'It may have been deleted on another device.',
        actionLabel: 'Go back',
        onAction: () => context.pop(),
      );
    } else if (locationsAsync != null && !_loaded) {
      body = locationsAsync.hasError
          ? ErrorView(
              AppStrings.somethingWentWrong,
              () => ref.invalidate(locationsProvider),
            )
          : const Center(child: CircularProgressIndicator());
    } else if (sectionsAsync.hasValue) {
      showForm = true;
      body = _buildForm(context, sectionsAsync.requireValue);
    } else if (sectionsAsync.hasError) {
      body = ErrorView(
        AppStrings.somethingWentWrong,
        () => ref.invalidate(sectionsProvider),
      );
    } else {
      body = const Center(child: CircularProgressIndicator());
    }

    return PopScope(
      canPop: !_dirty || removed,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmDiscard();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_isEdit ? 'Edit location' : 'New location'),
          actions: [
            const AdminPill(),
            if (showForm && existing != null)
              PopupMenuButton<String>(
                onSelected: (v) {
                  if (v == 'route') {
                    context.push('/admin/locations/${existing.id}/route');
                  } else {
                    _delete(existing);
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'route', child: Text('Edit route')),
                  PopupMenuItem(
                    value: 'delete',
                    child: Text(AppStrings.delete),
                  ),
                ],
              )
            else
              const SizedBox(width: WfSpace.sm),
          ],
        ),
        body: SafeArea(
          bottom: !showForm,
          child: Column(
            children: [
              const OfflineBanner(),
              Expanded(child: body),
            ],
          ),
        ),
        bottomNavigationBar: showForm
            ? _SaveBar(
                saving: _saving,
                onSave: _saving || _uploading ? null : _save,
              )
            : null,
      ),
    );
  }

  Widget _buildForm(BuildContext context, List<Section> sections) {
    final theme = Theme.of(context);
    final validSection = sections.any((s) => s.id == _sectionId);

    String? required(String? v, String message) =>
        (v == null || v.trim().isEmpty) ? message : null;

    return Form(
      key: _formKey,
      // Not a ListView: lazy children would unmount fields (skipping validation)
      // and the position card's GlobalKey (breaking ensureVisible).
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(WfSpace.gutter),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _PhotoCard(
              imageUrl: _imageUrl,
              uploading: _uploading,
              failed: _uploadFailed,
              onPick: _pickPhoto,
              onRemove: _removePhoto,
            ),
            const SizedBox(height: WfSpace.xl),
            Text('Details', style: theme.textTheme.titleMedium),
            const SizedBox(height: WfSpace.md),
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(
                labelText: 'Location name *',
                hintText: 'e.g. Computer Lab 3',
              ),
              textInputAction: TextInputAction.next,
              textCapitalization: TextCapitalization.words,
              onChanged: (_) => _markDirty(),
              validator: (v) => required(v, 'Enter a name'),
            ),
            const SizedBox(height: WfSpace.lg),
            DropdownButtonFormField<String>(
              // Re-key when the section list changes so the value stays in items.
              key: ValueKey(Object.hashAll(sections.map((s) => s.id))),
              initialValue: validSection ? _sectionId : null,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: '${AppStrings.section} *',
                helperText: sections.isEmpty ? 'Create a section first' : null,
              ),
              items: [
                for (final s in sections)
                  DropdownMenuItem(
                    value: s.id,
                    child: _SectionOption(section: s),
                  ),
              ],
              onChanged: (v) {
                _sectionId = v;
                _markDirty();
              },
              validator: (v) => v == null ? 'Choose a section' : null,
            ),
            const SizedBox(height: WfSpace.lg),
            TextFormField(
              controller: _building,
              decoration: const InputDecoration(
                labelText: '${AppStrings.building} *',
                hintText: 'e.g. Academic Block C',
              ),
              textInputAction: TextInputAction.next,
              textCapitalization: TextCapitalization.words,
              onChanged: (_) => _markDirty(),
              validator: (v) => required(v, 'Enter a building'),
            ),
            const SizedBox(height: WfSpace.lg),
            TextFormField(
              controller: _floor,
              decoration: const InputDecoration(
                labelText: AppStrings.floor,
                hintText: 'e.g. Ground, 1st, 2nd',
              ),
              textInputAction: TextInputAction.next,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (_) => _markDirty(),
            ),
            const SizedBox(height: WfSpace.lg),
            TextFormField(
              controller: _room,
              decoration: const InputDecoration(
                labelText: AppStrings.room,
                hintText: 'e.g. C-003',
              ),
              textInputAction: TextInputAction.next,
              textCapitalization: TextCapitalization.characters,
              onChanged: (_) => _markDirty(),
            ),
            const SizedBox(height: WfSpace.lg),
            TextFormField(
              controller: _person,
              decoration: const InputDecoration(
                labelText: AppStrings.personInCharge,
                hintText: 'e.g. Dr. Ahmed Raza',
                helperText: 'Visitors can search by this name',
              ),
              textInputAction: TextInputAction.next,
              textCapitalization: TextCapitalization.words,
              onChanged: (_) => _markDirty(),
            ),
            const SizedBox(height: WfSpace.lg),
            TextFormField(
              controller: _description,
              decoration: const InputDecoration(
                labelText: AppStrings.description,
                hintText: 'e.g. Entrance is at the back of Block C',
                alignLabelWithHint: true,
              ),
              minLines: 3,
              maxLines: 5,
              maxLength: 200,
              keyboardType: TextInputType.multiline,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (_) => _markDirty(),
            ),
            const SizedBox(height: WfSpace.xl),
            _PositionCard(
              key: _positionKey,
              point: _point,
              showError: _positionError,
              locating: _locating,
              permission: _permission,
              onPick: _pickOnMap,
              onUseMine: _useMyLocation,
            ),
            const SizedBox(height: WfSpace.lg),
          ],
        ),
      ),
    );
  }
}

class _SectionOption extends StatelessWidget {
  const _SectionOption({required this.section});

  final Section section;

  @override
  Widget build(BuildContext context) {
    final style = SectionStyle.of(section.iconKey);
    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: style.bg(context),
            borderRadius: BorderRadius.circular(WfRadius.sm),
          ),
          child: Icon(
            style.icon,
            size: WfSize.iconSm,
            color: style.fg(context),
          ),
        ),
        const SizedBox(width: WfSpace.md),
        Expanded(
          child: Text(
            section.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _PhotoCard extends StatelessWidget {
  const _PhotoCard({
    required this.imageUrl,
    required this.uploading,
    required this.failed,
    required this.onPick,
    required this.onRemove,
  });

  final String? imageUrl;
  final bool uploading;
  final bool failed;
  final VoidCallback onPick;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final url = imageUrl;

    final Widget content = url == null
        ? ColoredBox(
            color: scheme.surfaceContainerHighest,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.add_a_photo_rounded,
                    color: scheme.onSurfaceVariant,
                  ),
                  const SizedBox(height: WfSpace.sm),
                  Text(
                    uploading ? 'Uploading photo' : 'Add a photo (optional)',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          )
        : CachedNetworkImage(
            imageUrl: cloudinaryTransform(url, w: 1600, h: 900),
            fit: BoxFit.cover,
            placeholder: (_, _) =>
                ColoredBox(color: scheme.surfaceContainerHighest),
            errorWidget: (_, _, _) => ColoredBox(
              color: scheme.surfaceContainerHighest,
              child: Icon(
                Icons.broken_image_rounded,
                color: scheme.onSurfaceVariant,
              ),
            ),
          );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Card(
          child: AspectRatio(
            aspectRatio: 16 / 9,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Semantics(
                  button: url == null,
                  label: url == null ? 'Add a photo' : 'Location photo',
                  child: InkWell(
                    onTap: url == null && !uploading ? onPick : null,
                    child: content,
                  ),
                ),
                if (uploading)
                  const Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: LinearProgressIndicator(),
                  ),
              ],
            ),
          ),
        ),
        if (url != null) ...[
          const SizedBox(height: WfSpace.sm),
          Wrap(
            spacing: WfSpace.sm,
            runSpacing: WfSpace.sm,
            children: [
              OutlinedButton.icon(
                onPressed: uploading ? null : onPick,
                icon: const Icon(Icons.sync_rounded),
                label: const Text('Replace'),
              ),
              TextButton.icon(
                onPressed: uploading ? null : onRemove,
                icon: const Icon(Icons.delete_outline_rounded),
                label: const Text('Remove'),
              ),
            ],
          ),
        ],
        if (failed) ...[
          const SizedBox(height: WfSpace.sm),
          Text(
            'Photo upload failed. Check internet and try again.',
            style: theme.textTheme.bodyMedium?.copyWith(color: scheme.error),
          ),
        ],
      ],
    );
  }
}

class _PositionCard extends StatelessWidget {
  const _PositionCard({
    super.key,
    required this.point,
    required this.showError,
    required this.locating,
    required this.permission,
    required this.onPick,
    required this.onUseMine,
  });

  final LatLng? point;
  final bool showError;
  final bool locating;
  final LocationAccess? permission;
  final VoidCallback onPick;
  final VoidCallback onUseMine;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final p = point;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(WfSpace.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Position *', style: theme.textTheme.titleMedium),
            const SizedBox(height: WfSpace.md),
            ClipRRect(
              borderRadius: BorderRadius.circular(WfRadius.lg),
              child: SizedBox(
                height: 160,
                // Preview only: the picker screen handles gestures.
                child: IgnorePointer(
                  child: CampusMap(
                    // CampusMap reads its centre once, so rebuild it when the point moves.
                    key: ValueKey(p),
                    center: p ?? AppConfig.campusCenter,
                    interactive: false,
                    children: [
                      if (p != null)
                        MarkerLayer(
                          markers: [
                            Marker(
                              point: p,
                              width: DestinationPin.size,
                              height: DestinationPin.size,
                              alignment: Alignment.topCenter,
                              child: const DestinationPin(),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: WfSpace.md),
            if (p != null)
              Text(
                '${p.latitude.toStringAsFixed(5)}, ${p.longitude.toStringAsFixed(5)}',
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontFeatures: _tabular,
                ),
              )
            else
              Row(
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    size: WfSize.iconSm,
                    color: WfColors.warningOn(context),
                  ),
                  const SizedBox(width: WfSpace.sm),
                  Expanded(
                    child: Text(
                      'No position set yet',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: WfColors.warningOn(context),
                      ),
                    ),
                  ),
                ],
              ),
            if (showError && p == null) ...[
              const SizedBox(height: WfSpace.xs),
              Text(
                'Set a position: pick on map or use your location.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.error,
                ),
              ),
            ],
            const SizedBox(height: WfSpace.md),
            Wrap(
              spacing: WfSpace.sm,
              runSpacing: WfSpace.sm,
              children: [
                OutlinedButton.icon(
                  onPressed: onPick,
                  icon: const Icon(Icons.pin_drop_rounded),
                  label: const Text('Pick on map'),
                ),
                OutlinedButton.icon(
                  onPressed: locating ? null : onUseMine,
                  icon: locating
                      ? const SizedBox.square(
                          dimension: WfSize.iconSm,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.my_location_rounded),
                  label: const Text('Use my location'),
                ),
              ],
            ),
            if (permission != null) ...[
              const SizedBox(height: WfSpace.md),
              _PermissionBanner(
                forever: permission == LocationAccess.deniedForever,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PermissionBanner extends StatelessWidget {
  const _PermissionBanner({required this.forever});

  final bool forever;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(WfSpace.md),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(WfRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.location_disabled_rounded,
                size: WfSize.iconSm,
                color: scheme.onSurfaceVariant,
              ),
              const SizedBox(width: WfSpace.sm),
              Expanded(
                child: Text(
                  'Location permission is off. You can still tap the map.',
                  style: theme.textTheme.bodyMedium,
                ),
              ),
            ],
          ),
          if (forever)
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: Geolocator.openAppSettings,
                child: const Text('Open settings'),
              ),
            ),
        ],
      ),
    );
  }
}

class _SaveBar extends StatelessWidget {
  const _SaveBar({required this.saving, required this.onSave});

  final bool saving;
  final VoidCallback? onSave;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        border: Border(top: BorderSide(color: scheme.outline)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            WfSpace.gutter,
            WfSpace.md,
            WfSpace.gutter,
            WfSpace.md,
          ),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: onSave,
              child: saving
                  ? SizedBox.square(
                      dimension: WfSize.icon,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    )
                  : const Text(
                      'Save location',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
