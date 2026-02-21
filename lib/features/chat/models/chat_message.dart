import 'package:aluminum/features/chat/models/chat_attachment.dart';
import 'package:aluminum/features/chat/models/chat_role.dart';

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.role,
    required this.content,
    required this.timestamp,
    this.generationId,
    this.attachments = const [],
  });

  final String id;
  final ChatRole role;
  final String content;
  final DateTime timestamp;
  final String? generationId;
  final List<ChatAttachment> attachments;

  ChatMessage copyWith({
    String? content,
    String? generationId,
    List<ChatAttachment>? attachments,
  }) {
    return ChatMessage(
      id: id,
      role: role,
      content: content ?? this.content,
      timestamp: timestamp,
      generationId: generationId ?? this.generationId,
      attachments: attachments ?? this.attachments,
    );
  }
}
