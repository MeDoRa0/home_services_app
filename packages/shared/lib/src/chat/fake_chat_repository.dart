import 'dart:async';
import 'dart:typed_data';

import '../data/data_failure.dart';
import '../data/fake_requests.dart';
import 'chat_message.dart';
import 'chat_repository.dart';

/// An in-memory [ChatRepository] for tests, with one chat.
class FakeChatRepository with FakeRequests implements ChatRepository {
  /// Newest first.
  final List<ChatMessage> messages = [];

  /// Whether sending fails with `CHAT_CLOSED`.
  bool isClosed = false;

  /// The image in the last [send].
  Uint8List? sentImage;

  final _changes = StreamController<void>.broadcast();

  /// Adds a message as if the other side had sent it.
  void receive(String body) {
    _add(isMine: false, body: body);
    _changes.add(null);
  }

  @override
  Future<List<ChatMessage>> getMessages(
    String negotiationId, {
    required int limit,
  }) async {
    await request();
    return messages.take(limit).toList();
  }

  @override
  Stream<void> messageChanges(String negotiationId) => _changes.stream;

  @override
  Future<String> getImageUrl(String path) async {
    await request();
    return 'https://example.com/$path';
  }

  @override
  Future<void> send(
    String negotiationId, {
    String? body,
    Uint8List? image,
  }) async {
    await request();
    if (isClosed) throw const DataFailure('CHAT_CLOSED');
    sentImage = image;
    _add(
      isMine: true,
      body: body,
      imagePath: image == null ? null : 'user-1/${messages.length + 1}.jpg',
    );
  }

  void _add({required bool isMine, String? body, String? imagePath}) =>
      messages.insert(
        0,
        ChatMessage(
          id: 'message-${messages.length + 1}',
          isMine: isMine,
          body: body,
          imagePath: imagePath,
          createdAt: DateTime.utc(2026, 3, 1, 10, messages.length),
        ),
      );
}
