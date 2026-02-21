import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:aluminum/features/chat/models/chat_attachment.dart';
import 'package:aluminum/features/chat/models/chat_message.dart';
import 'package:aluminum/features/chat/models/chat_role.dart';
import 'package:aluminum/features/generation/models/generation_history_entry.dart';
import 'package:aluminum/features/studio/services/studio_history_store.dart';
import 'package:path_provider/path_provider.dart';

StudioHistoryStore createPlatformStudioHistoryStore() {
  return IoStudioHistoryStore();
}

class IoStudioHistoryStore implements StudioHistoryStore {
  static const _fileName = 'studio_history.json';

  @override
  Future<StudioHistorySnapshot?> load() async {
    final file = await _historyFile();
    if (!await file.exists()) {
      return null;
    }

    try {
      final raw = await file.readAsString();
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        return null;
      }

      final messagesNode = decoded['messages'];
      final outputsNode = decoded['outputs'];
      final promptControlsNode = decoded['promptControls'];
      final generationSettingsNode = decoded['generationSettings'];

      final messages = <ChatMessage>[];
      if (messagesNode is List<dynamic>) {
        for (final item in messagesNode) {
          if (item is! Map<String, dynamic>) {
            continue;
          }
          final parsed = _chatMessageFromJson(item);
          if (parsed != null) {
            messages.add(parsed);
          }
        }
      }

      final outputs = <GenerationHistoryEntry>[];
      if (outputsNode is List<dynamic>) {
        for (final item in outputsNode) {
          if (item is! Map<String, dynamic>) {
            continue;
          }
          final parsed = GenerationHistoryEntry.fromJson(item);
          if (parsed.id.isNotEmpty && parsed.modelUrl.isNotEmpty) {
            outputs.add(parsed);
          }
        }
      }

      StudioPromptControls promptControls = const StudioPromptControls();
      if (promptControlsNode is Map<String, dynamic>) {
        promptControls = StudioPromptControls.fromJson(promptControlsNode);
      } else if (promptControlsNode is Map) {
        promptControls = StudioPromptControls.fromJson(
          Map<String, dynamic>.from(promptControlsNode),
        );
      }

      StudioGenerationSettings generationSettings =
          const StudioGenerationSettings();
      if (generationSettingsNode is Map<String, dynamic>) {
        generationSettings = StudioGenerationSettings.fromJson(
          generationSettingsNode,
        );
      } else if (generationSettingsNode is Map) {
        generationSettings = StudioGenerationSettings.fromJson(
          Map<String, dynamic>.from(generationSettingsNode),
        );
      }

      return StudioHistorySnapshot(
        messages: messages,
        outputs: outputs,
        promptControls: promptControls,
        generationSettings: generationSettings,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> save(StudioHistorySnapshot snapshot) async {
    final file = await _historyFile();
    final payload = <String, dynamic>{
      'version': 3,
      'messages': snapshot.messages
          .map(_chatMessageToJson)
          .toList(growable: false),
      'outputs': snapshot.outputs
          .map((item) => item.toJson())
          .toList(growable: false),
      'promptControls': snapshot.promptControls.toJson(),
      'generationSettings': snapshot.generationSettings.toJson(),
    };
    await file.writeAsString(jsonEncode(payload), flush: true);
  }

  Future<File> _historyFile() async {
    final base = await getApplicationSupportDirectory();
    final file = File('${base.path}/$_fileName');
    final parent = file.parent;
    if (!await parent.exists()) {
      await parent.create(recursive: true);
    }
    return file;
  }

  Map<String, dynamic> _chatMessageToJson(ChatMessage message) {
    return <String, dynamic>{
      'id': message.id,
      'role': message.role.name,
      'content': message.content,
      'timestamp': message.timestamp.toIso8601String(),
      'generationId': message.generationId,
      'attachments': message.attachments
          .map(
            (item) => <String, dynamic>{
              'id': item.id,
              'name': item.name,
              'sizeBytes': item.sizeBytes,
              'mimeType': item.mimeType,
              'extension': item.extension,
            },
          )
          .toList(growable: false),
    };
  }

  ChatMessage? _chatMessageFromJson(Map<String, dynamic> json) {
    final id = (json['id'] ?? '').toString().trim();
    final content = (json['content'] ?? '').toString();
    if (id.isEmpty || content.isEmpty) {
      return null;
    }

    final role = _parseRole((json['role'] ?? '').toString());
    final timestampRaw = (json['timestamp'] ?? '').toString();
    final timestamp = DateTime.tryParse(timestampRaw) ?? DateTime.now();

    final attachments = <ChatAttachment>[];
    final attachmentNode = json['attachments'];
    if (attachmentNode is List<dynamic>) {
      for (final item in attachmentNode) {
        if (item is! Map<String, dynamic>) {
          continue;
        }
        final parsed = _attachmentFromJson(item);
        if (parsed != null) {
          attachments.add(parsed);
        }
      }
    }

    return ChatMessage(
      id: id,
      role: role,
      content: content,
      timestamp: timestamp,
      generationId: (json['generationId'] as String?)?.trim(),
      attachments: attachments,
    );
  }

  ChatRole _parseRole(String value) {
    return ChatRole.values.firstWhere(
      (item) => item.name == value,
      orElse: () => ChatRole.system,
    );
  }

  ChatAttachment? _attachmentFromJson(Map<String, dynamic> json) {
    final id = (json['id'] ?? '').toString().trim();
    final name = (json['name'] ?? '').toString().trim();
    final sizeRaw = json['sizeBytes'];
    final sizeBytes = sizeRaw is int ? sizeRaw : int.tryParse('$sizeRaw') ?? 0;

    if (id.isEmpty || name.isEmpty || sizeBytes < 0) {
      return null;
    }

    return ChatAttachment(
      id: id,
      name: name,
      bytes: Uint8List(0),
      sizeBytes: sizeBytes,
      mimeType: (json['mimeType'] as String?)?.trim(),
      extension: (json['extension'] as String?)?.trim(),
    );
  }
}
