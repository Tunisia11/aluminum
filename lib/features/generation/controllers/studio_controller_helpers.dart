part of 'studio_controller.dart';

extension StudioControllerCoreHelpers on StudioController {
  void _seedSystemMessages() {
    _append(
      role: ChatRole.system,
      content:
          '${config.companyName} AI Studio is ready. '
          'Describe your architecture request and add references '
          '(images, PDFs, CAD exports, or any supporting files).',
      notify: false,
    );

    _append(
      role: ChatRole.system,
      content:
          'Use Product Catalog (top-right box icon) to add/manage aluminum products used for grounding.',
      notify: false,
    );

    if (!config.is3dReady) {
      final missing = config.missing3dKeys.join(', ');
      _append(
        role: ChatRole.system,
        content: 'API configuration missing: $missing.',
        notify: false,
      );
    }
  }

  String _append({
    required ChatRole role,
    required String content,
    List<ChatAttachment> attachments = const <ChatAttachment>[],
    bool notify = true,
  }) {
    final id = _nextId();
    _messages.add(
      ChatMessage(
        id: id,
        role: role,
        content: content,
        timestamp: DateTime.now(),
        attachments: attachments,
      ),
    );

    if (notify) {
      _notify();
    }

    _schedulePersistHistory();
    return id;
  }

  void _updateMessageContent(String messageId, String content) {
    final index = _messages.indexWhere((item) => item.id == messageId);
    if (index < 0) {
      return;
    }

    _messages[index] = _messages[index].copyWith(content: content);
    _notify();
    _schedulePersistHistory();
  }

  void _setStatus(GenerationStatus next, {bool notify = true}) {
    _status = next;
    if (notify) {
      _notify();
    }
  }

  String _nextId() {
    return DateTime.now().microsecondsSinceEpoch.toString();
  }

  String? _latestUserPrompt() {
    for (var index = _messages.length - 1; index >= 0; index--) {
      final message = _messages[index];
      if (message.role == ChatRole.user) {
        return message.content.trim();
      }
    }
    return null;
  }

  ChatAttachment? _pickVideoReferenceImage() {
    final fromLastSuccessful = _lastSuccessfulAttachments
        .where((item) => item.isImage && item.bytes.isNotEmpty)
        .toList(growable: false);
    if (fromLastSuccessful.isNotEmpty) {
      return _pickLargestImage(fromLastSuccessful);
    }

    for (var index = _messages.length - 1; index >= 0; index--) {
      final message = _messages[index];
      if (message.role != ChatRole.user || message.attachments.isEmpty) {
        continue;
      }
      final images = message.attachments
          .where((item) => item.isImage && item.bytes.isNotEmpty)
          .toList(growable: false);
      if (images.isNotEmpty) {
        return _pickLargestImage(images);
      }
    }
    return null;
  }

  ChatAttachment _pickLargestImage(List<ChatAttachment> images) {
    var best = images.first;
    for (var index = 1; index < images.length; index++) {
      final current = images[index];
      if (current.sizeBytes > best.sizeBytes) {
        best = current;
      }
    }
    return best;
  }

  bool _canReuseLastOutput(String prompt, List<ChatAttachment> attachments) {
    if (_lastSuccessfulPrompt == null ||
        _lastSuccessfulEffectivePrompt == null ||
        _currentModelUrl == null ||
        _currentModelUrl!.isEmpty) {
      return false;
    }

    if (attachments.isNotEmpty) {
      return false;
    }

    final lastRunAt = _lastSuccessfulAt;
    if (lastRunAt == null) {
      return false;
    }

    if (DateTime.now().difference(lastRunAt) > const Duration(seconds: 90)) {
      return false;
    }

    final currentEffective = _buildEffective3dPrompt(prompt);
    return _lastSuccessfulPrompt == prompt &&
        _lastSuccessfulEffectivePrompt == currentEffective;
  }

  CatalogProduct? _pickBestCatalogFallback(
    String prompt,
    List<CatalogProduct> candidates,
  ) {
    if (candidates.isEmpty) {
      return null;
    }
    if (candidates.length == 1) {
      return candidates.first;
    }

    final lower = prompt.toLowerCase();
    final mentionsWindow = lower.contains('window') || lower.contains('win');
    final mentionsDoor = lower.contains('door');
    final mentionsFacade =
        lower.contains('facade') || lower.contains('building');

    var bestScore = -1;
    CatalogProduct? best;
    for (final product in candidates) {
      var score = 0;
      final type = product.type.toLowerCase();
      final code = product.code.toLowerCase();
      final normalizedCode = code.replaceAll(RegExp(r'[^a-z0-9]+'), '');
      final normalizedPrompt = lower.replaceAll(RegExp(r'[^a-z0-9]+'), '');

      if (mentionsWindow && type.contains('window')) {
        score += 5;
      }
      if (mentionsDoor && type.contains('door')) {
        score += 5;
      }
      if (mentionsFacade && type.contains('facade')) {
        score += 4;
      }
      if (lower.contains(code) || lower.contains('#$code')) {
        score += 8;
      }
      if (normalizedCode.length >= 3 &&
          normalizedPrompt.contains(normalizedCode)) {
        score += 4;
      }
      if (product.imageAssets.isNotEmpty) {
        score += 2;
      }
      if (score > bestScore) {
        bestScore = score;
        best = product;
      }
    }

    if (bestScore <= 0) {
      return null;
    }
    return best;
  }
}
