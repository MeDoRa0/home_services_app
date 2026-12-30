import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/jpeg_upload.dart';
import '../data/supabase_request.dart';
import '../data/table_changes.dart';
import 'chat_message.dart';

final chatRepositoryProvider = Provider<ChatRepository>(
  (ref) => SupabaseChatRepository(Supabase.instance.client),
);

/// The chat of a negotiation. It is open until the negotiation ends without a
/// booking, or the booking ends. Methods throw only `DataFailure`.
abstract interface class ChatRepository {
  /// The last [limit] messages, newest first. Empty once the chat is closed.
  Future<List<ChatMessage>> getMessages(
    String negotiationId, {
    required int limit,
  });

  /// Emits when [getMessages] should be read again.
  Stream<void> messageChanges(String negotiationId);

  /// A link to the image of a message that works for an hour.
  Future<String> getImageUrl(String path);

  /// Sends a text, or a JPEG [image] of at most 5 MB, or both. Fails with
  /// `CHAT_CLOSED` once the chat is closed.
  Future<void> send(String negotiationId, {String? body, Uint8List? image});
}

class SupabaseChatRepository implements ChatRepository {
  const SupabaseChatRepository(this._client);

  static const _bucket = 'chat-media';

  final SupabaseClient _client;

  @override
  Future<List<ChatMessage>> getMessages(
    String negotiationId, {
    required int limit,
  }) => guardRequest(() async {
    final userId = requireUserId(_client);
    final rows = await _client
        .from('chat_messages')
        .select('id, sender_id, body, image_path, created_at')
        .eq('negotiation_id', negotiationId)
        .order('created_at')
        .order('id')
        .limit(limit);
    return [for (final row in rows) ChatMessage.fromJson(row, userId: userId)];
  });

  @override
  Stream<void> messageChanges(String negotiationId) => tableChanges(
    _client,
    table: 'chat_messages',
    column: 'negotiation_id',
    value: negotiationId,
  );

  @override
  Future<String> getImageUrl(String path) => guardRequest(
    () => _client.storage.from(_bucket).createSignedUrl(path, 60 * 60),
  );

  @override
  Future<void> send(String negotiationId, {String? body, Uint8List? image}) =>
      guardRequest(() async {
        final path = image == null
            ? null
            : await uploadJpeg(_client, bucket: _bucket, bytes: image);
        await _client.rpc<void>(
          'send_message',
          params: {
            'p_negotiation_id': negotiationId,
            'p_body': body,
            'p_image_path': path,
          },
        );
      });
}
