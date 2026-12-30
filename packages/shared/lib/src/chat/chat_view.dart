import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/change_counter.dart';
import '../l10n/shared_localizations.dart';
import '../theme/app_theme.dart';
import '../utils/cairo_time.dart';
import '../utils/error_message.dart';
import '../utils/text_direction.dart';
import '../widgets/empty_view.dart';
import '../widgets/error_view.dart';
import '../widgets/loading_view.dart';
import '../widgets/photo_grid.dart';
import '../widgets/show_failure.dart';
import 'chat_message.dart';
import 'chat_repository.dart';

const _pageSize = 50;

final _changesProvider = NotifierProvider.autoDispose
    .family<ChangeCounter, int, String>(
      (negotiationId) => ChangeCounter(
        (ref) =>
            ref.watch(chatRepositoryProvider).messageChanges(negotiationId),
      ),
    );

/// How many messages of a chat are loaded.
final _limitProvider = NotifierProvider.autoDispose.family<_Limit, int, String>(
  (_) => _Limit(),
);

class _Limit extends Notifier<int> {
  @override
  int build() => _pageSize;

  void increase() => state += _pageSize;
}

/// Newest first. The old messages stay while they are read again.
final _messagesProvider = FutureProvider.autoDispose
    .family<List<ChatMessage>, String>((ref, negotiationId) {
      ref.watch(_changesProvider(negotiationId));
      return ref
          .watch(chatRepositoryProvider)
          .getMessages(
            negotiationId,
            limit: ref.watch(_limitProvider(negotiationId)),
          );
    }, retry: (_, _) => null);

final _imageUrlProvider = FutureProvider.autoDispose.family<String, String>(
  (ref, path) => ref.watch(chatRepositoryProvider).getImageUrl(path),
  retry: (_, _) => null,
);

/// The chat of a negotiation with a field to write in, for the body of a
/// screen. Show it only while the chat is open: a closed one is empty.
class ChatView extends ConsumerWidget {
  const ChatView({
    super.key,
    required this.negotiationId,
    required this.pickImage,
  });

  final String negotiationId;

  /// Lets the user choose a photo as a JPEG file, or returns null. It tells
  /// the user about its own errors.
  final Future<Uint8List?> Function() pickImage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = _messagesProvider(negotiationId);
    final messages = ref.watch(provider);
    return Column(
      children: [
        Expanded(
          child: switch (messages) {
            AsyncValue(value: final items?) => _MessageList(
              messages: items,
              // A full page means that there may be more.
              onMore: items.length < ref.watch(_limitProvider(negotiationId))
                  ? null
                  : ref.read(_limitProvider(negotiationId).notifier).increase,
            ),
            AsyncValue(:final error?, isLoading: false) => ErrorView(
              message: failureMessage(SharedLocalizations.of(context), error),
              onRetry: () => ref.invalidate(provider),
            ),
            _ => const LoadingView(),
          },
        ),
        _Composer(negotiationId: negotiationId, pickImage: pickImage),
      ],
    );
  }
}

class _MessageList extends StatelessWidget {
  const _MessageList({required this.messages, required this.onMore});

  final List<ChatMessage> messages;

  /// Null when every message is loaded.
  final VoidCallback? onMore;

  @override
  Widget build(BuildContext context) {
    final l10n = SharedLocalizations.of(context);
    if (messages.isEmpty) {
      return EmptyView(icon: Icons.chat_outlined, title: l10n.chatEmpty);
    }
    return ListView(
      // Starts at the bottom, and stays there when a message arrives.
      reverse: true,
      padding: const EdgeInsetsDirectional.all(AppSpacing.lg),
      children: [
        for (final message in messages)
          _Bubble(key: ValueKey(message.id), message: message),
        if (onMore != null)
          TextButton(onPressed: onMore, child: Text(l10n.chatOlder)),
      ],
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({super.key, required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final color = message.isMine ? colors.onPrimary : colors.onSurface;
    return Align(
      alignment: message.isMine
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 280),
        margin: const EdgeInsetsDirectional.only(bottom: AppSpacing.sm),
        padding: const EdgeInsetsDirectional.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: message.isMine ? colors.primary : colors.surface,
          border: message.isMine
              ? null
              : Border.all(color: colors.outlineVariant),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (message.imagePath case final path?) _ChatImage(path: path),
            if (message.body case final body?)
              Text(
                body,
                textDirection: directionOf(body),
                style: TextStyle(color: color),
              ),
            Text(
              formatCairoTime(
                message.createdAt,
                Localizations.localeOf(context),
              ),
              style: theme.textTheme.bodySmall?.copyWith(color: color),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChatImage extends ConsumerWidget {
  const _ChatImage({required this.path});

  static const _size = 160.0;

  final String path;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final url = ref.watch(_imageUrlProvider(path));
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: AppSpacing.xs),
      child: switch (url) {
        AsyncValue(value: final url?) => PhotoTile(url: url, size: _size),
        AsyncValue(hasError: true, isLoading: false) => SizedBox.square(
          dimension: _size,
          child: IconButton.filledTonal(
            onPressed: () => ref.invalidate(_imageUrlProvider(path)),
            icon: const Icon(Icons.refresh),
            tooltip: SharedLocalizations.of(context).retry,
          ),
        ),
        _ => const SizedBox.square(dimension: _size, child: LoadingView()),
      },
    );
  }
}

class _Composer extends ConsumerStatefulWidget {
  const _Composer({required this.negotiationId, required this.pickImage});

  final String negotiationId;
  final Future<Uint8List?> Function() pickImage;

  @override
  ConsumerState<_Composer> createState() => _ComposerState();
}

class _ComposerState extends ConsumerState<_Composer> {
  final _text = TextEditingController();
  bool _isBusy = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _sendText() async {
    final body = _text.text.trim();
    if (body.isEmpty) return;
    // A text that was not sent stays in the field.
    if (await _send(body: body)) _text.clear();
  }

  Future<void> _sendImage() async {
    setState(() => _isBusy = true);
    final image = await widget.pickImage();
    if (!mounted) return;
    if (image == null) {
      setState(() => _isBusy = false);
    } else {
      await _send(image: image);
    }
  }

  /// Whether it was sent and the chat is still on the screen.
  Future<bool> _send({String? body, Uint8List? image}) async {
    setState(() => _isBusy = true);
    final repository = ref.read(chatRepositoryProvider);
    final isSent = await runOrShowFailure(
      context,
      () => repository.send(widget.negotiationId, body: body, image: image),
    );
    if (!mounted) return false;
    setState(() => _isBusy = false);
    // Does not wait for the server to report the message.
    if (isSent) ref.invalidate(_messagesProvider(widget.negotiationId));
    return isSent;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SharedLocalizations.of(context);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsetsDirectional.all(AppSpacing.sm),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            IconButton(
              onPressed: _isBusy ? null : _sendImage,
              icon: const Icon(Icons.image_outlined),
              tooltip: l10n.chatAddImage,
            ),
            Expanded(
              child: TextField(
                controller: _text,
                // Read-only instead of disabled, so the keyboard stays open.
                readOnly: _isBusy,
                minLines: 1,
                maxLines: 4,
                inputFormatters: [LengthLimitingTextInputFormatter(1000)],
                decoration: InputDecoration(hintText: l10n.chatMessage),
              ),
            ),
            IconButton(
              onPressed: _isBusy ? null : _sendText,
              icon: const Icon(Icons.send),
              color: Theme.of(context).colorScheme.primary,
              tooltip: l10n.chatSend,
            ),
          ],
        ),
      ),
    );
  }
}
