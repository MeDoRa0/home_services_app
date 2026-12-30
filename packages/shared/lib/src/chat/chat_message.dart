/// A message has a text, an image, or both.
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.isMine,
    this.body,
    this.imagePath,
    required this.createdAt,
  });

  ChatMessage.fromJson(Map<String, dynamic> json, {required String userId})
    : id = json['id'] as String,
      isMine = json['sender_id'] == userId,
      body = json['body'] as String?,
      imagePath = json['image_path'] as String?,
      createdAt = DateTime.parse(json['created_at'] as String).toUtc();

  final String id;

  /// Whether the signed-in user sent it.
  final bool isMine;
  final String? body;

  /// A private file. `ChatRepository.getImageUrl` makes a link to it.
  final String? imagePath;
  final DateTime createdAt;
}
