import 'package:aluminum/features/chat/models/chat_message.dart';
import 'package:aluminum/features/chat/models/chat_role.dart';
import 'package:flutter/material.dart';

class MessageBubble extends StatelessWidget {
  const MessageBubble({required this.message, super.key});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final isUser = message.role == ChatRole.user;
    final alignment = isUser ? Alignment.centerRight : Alignment.centerLeft;
    final bubbleColor = switch (message.role) {
      ChatRole.user => const Color(0xFF0A6E8F),
      ChatRole.assistant => Colors.white,
      ChatRole.system => const Color(0xFFE9F2F6),
    };
    final textColor = isUser ? Colors.white : const Color(0xFF163247);

    return Align(
      alignment: alignment,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 6),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: bubbleColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFCEE1EC)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    message.role.label,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: textColor.withValues(alpha: 0.9),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _timeString(message.timestamp),
                    style: TextStyle(
                      fontSize: 11,
                      color: textColor.withValues(alpha: 0.75),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                message.content,
                style: TextStyle(color: textColor, fontSize: 14, height: 1.35),
              ),
              if (message.attachments.isNotEmpty) ...<Widget>[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: message.attachments
                      .map(
                        (attachment) => Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: isUser
                                ? Colors.white.withValues(alpha: 0.22)
                                : const Color(0xFFF4F8FB),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '${attachment.name} (${attachment.prettySize})',
                            style: TextStyle(
                              fontSize: 12,
                              color: textColor.withValues(alpha: 0.95),
                            ),
                          ),
                        ),
                      )
                      .toList(growable: false),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String _timeString(DateTime time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}
