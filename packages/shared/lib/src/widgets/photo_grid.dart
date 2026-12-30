import 'package:material_ui/material_ui.dart';

import '../l10n/shared_localizations.dart';
import '../theme/app_theme.dart';
import 'app_card.dart';
import 'loading_view.dart';

/// Photos from the internet. Tapping one opens it on the whole screen.
class PhotoGrid extends StatelessWidget {
  const PhotoGrid({super.key, required this.urls});

  final List<String> urls;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [for (final url in urls) PhotoTile(url: url)],
    );
  }
}

/// A square photo that opens on the whole screen.
class PhotoTile extends StatelessWidget {
  const PhotoTile({super.key, required this.url, this.size = 96});

  final String url;
  final double size;

  void _open(BuildContext context) => showDialog<void>(
    context: context,
    useSafeArea: false,
    builder: (_) => _PhotoView(url: url),
  );

  @override
  Widget build(BuildContext context) {
    return Semantics(
      // Otherwise a single photo takes the width of the whole row.
      container: true,
      button: true,
      label: SharedLocalizations.of(context).photoOpen,
      child: SizedBox.square(
        dimension: size,
        child: AppCard(
          padding: EdgeInsetsDirectional.zero,
          onTap: () => _open(context),
          child: Image.network(
            url,
            width: size,
            height: size,
            fit: BoxFit.cover,
            cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).round(),
            errorBuilder: (_, _, _) => const Icon(Icons.broken_image_outlined),
          ),
        ),
      ),
    );
  }
}

class _PhotoView extends StatelessWidget {
  const _PhotoView({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    return Dialog.fullscreen(
      backgroundColor: Colors.black,
      child: Stack(
        children: [
          Positioned.fill(
            child: InteractiveViewer(
              child: Image.network(
                url,
                fit: BoxFit.contain,
                loadingBuilder: (_, image, progress) =>
                    progress == null ? image : const LoadingView(),
                errorBuilder: (_, _, _) => const Icon(
                  Icons.broken_image_outlined,
                  color: Colors.white,
                  size: 56,
                ),
              ),
            ),
          ),
          SafeArea(
            child: IconButton.filledTonal(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.close),
              tooltip: SharedLocalizations.of(context).photoClose,
            ),
          ),
        ],
      ),
    );
  }
}
