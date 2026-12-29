import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';

import '../l10n/l10n.dart';
import 'photo_picker.dart';

const maxRequestPhotos = 5;

/// The chosen photos, with buttons to add and remove.
class PhotoStrip extends ConsumerStatefulWidget {
  const PhotoStrip({super.key, required this.photos, required this.onChanged});

  final List<Uint8List> photos;

  /// Null disables the buttons.
  final ValueChanged<List<Uint8List>>? onChanged;

  @override
  ConsumerState<PhotoStrip> createState() => _PhotoStripState();
}

class _PhotoStripState extends ConsumerState<PhotoStrip> {
  bool _isPicking = false;

  Future<void> _pick({required bool useCamera}) async {
    // Otherwise the typed field gets the focus back, and the page jumps to it.
    FocusScope.of(context).unfocus();
    setState(() => _isPicking = true);
    final picker = ref.read(photoPickerProvider);
    try {
      final added = useCamera
          ? [?await picker.fromCamera()]
          : await picker.fromGallery(
              limit: maxRequestPhotos - widget.photos.length,
            );
      if (mounted && added.isNotEmpty) {
        widget.onChanged?.call([...widget.photos, ...added]);
      }
    } on PhotoFailure {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(context.l10n.photoFailed)));
      }
    }
    if (mounted) setState(() => _isPicking = false);
  }

  void _remove(int index) =>
      widget.onChanged?.call([...widget.photos]..removeAt(index));

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final canAdd =
        widget.onChanged != null &&
        !_isPicking &&
        widget.photos.length < maxRequestPhotos;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.photosHint(maxRequestPhotos)),
        const SizedBox(height: AppSpacing.sm),
        if (widget.photos.isNotEmpty) ...[
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final (index, bytes) in widget.photos.indexed)
                _PhotoTile(
                  bytes: bytes,
                  onRemove: widget.onChanged == null
                      ? null
                      : () => _remove(index),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        Wrap(
          spacing: AppSpacing.sm,
          children: [
            AppButton(
              label: l10n.photoFromCamera,
              icon: Icons.photo_camera_outlined,
              variant: AppButtonVariant.secondary,
              fullWidth: false,
              onPressed: canAdd ? () => _pick(useCamera: true) : null,
            ),
            AppButton(
              label: l10n.photoFromGallery,
              icon: Icons.photo_library_outlined,
              variant: AppButtonVariant.secondary,
              fullWidth: false,
              onPressed: canAdd ? () => _pick(useCamera: false) : null,
            ),
          ],
        ),
      ],
    );
  }
}

class _PhotoTile extends StatelessWidget {
  const _PhotoTile({required this.bytes, required this.onRemove});

  static const _size = 88.0;

  final Uint8List bytes;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: _size,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
            ),
            child: Image.memory(
              bytes,
              fit: BoxFit.cover,
              cacheWidth: (_size * MediaQuery.devicePixelRatioOf(context))
                  .round(),
              errorBuilder: (_, _, _) => const Icon(Icons.broken_image),
            ),
          ),
          Align(
            alignment: AlignmentDirectional.topEnd,
            child: IconButton.filled(
              onPressed: onRemove,
              icon: const Icon(Icons.close, size: 14),
              tooltip: context.l10n.photoRemove,
              // Small to see, but with a full-size touch target.
              style: IconButton.styleFrom(
                minimumSize: const Size.square(24),
                padding: EdgeInsets.zero,
                visualDensity: VisualDensity.standard,
                tapTargetSize: MaterialTapTargetSize.padded,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
