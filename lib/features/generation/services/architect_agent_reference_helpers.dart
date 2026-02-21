part of 'architect_agent.dart';

extension ArchitectAgentReferenceHelpers on ArchitectAgent {
  Future<({List<ChatAttachment> sceneImages, List<ChatAttachment> styleImages})>
  _partitionSceneAndStyleImages(
    List<ChatAttachment> imageAttachments, {
    required bool sceneIntent,
    required List<CatalogProduct> catalogProducts,
  }) async {
    if (!sceneIntent || imageAttachments.isEmpty || catalogProducts.isEmpty) {
      return (
        sceneImages: imageAttachments,
        styleImages: const <ChatAttachment>[],
      );
    }

    final catalogFingerprints = await _collectCatalogImageFingerprints(
      catalogProducts,
      maxCount: 40,
    );
    final catalogCodes = catalogProducts
        .map((product) => product.code.trim().toLowerCase())
        .where((code) => code.isNotEmpty)
        .toList(growable: false);

    final sceneImages = <ChatAttachment>[];
    final styleImages = <ChatAttachment>[];
    for (final attachment in imageAttachments) {
      final name = attachment.name.toLowerCase();
      final fileNameMatchesCatalog = catalogCodes.any(name.contains);
      final fingerprint = _imageFingerprint(attachment.bytes);
      final contentMatchesCatalog =
          fingerprint != null && catalogFingerprints.contains(fingerprint);
      if (fileNameMatchesCatalog || contentMatchesCatalog) {
        styleImages.add(attachment);
      } else {
        sceneImages.add(attachment);
      }
    }

    if (sceneImages.isEmpty) {
      return (sceneImages: imageAttachments, styleImages: styleImages);
    }
    return (sceneImages: sceneImages, styleImages: styleImages);
  }

  Future<Set<String>> _collectCatalogImageFingerprints(
    List<CatalogProduct> catalogProducts, {
    required int maxCount,
  }) async {
    final fingerprints = <String>{};
    for (final product in catalogProducts) {
      for (final asset in product.imageAssets) {
        final path = asset.path.trim();
        if (path.isEmpty) {
          continue;
        }
        final file = File(path);
        if (!await file.exists()) {
          continue;
        }
        try {
          final bytes = await file.readAsBytes();
          final fingerprint = _imageFingerprint(bytes);
          if (fingerprint != null && fingerprint.isNotEmpty) {
            fingerprints.add(fingerprint);
          }
          if (fingerprints.length >= maxCount) {
            return fingerprints;
          }
        } catch (_) {
          // Ignore unreadable asset.
        }
      }
    }
    return fingerprints;
  }

  String? _imageFingerprint(Uint8List bytes) {
    if (bytes.isEmpty) {
      return null;
    }
    final length = bytes.length;
    final headCount = length < 4096 ? length : 4096;
    final tailCount = length <= 4096 ? 0 : 4096;

    var hash = length;
    for (var index = 0; index < headCount; index++) {
      hash = ((hash * 131) ^ bytes[index]) & 0x7fffffff;
    }
    if (tailCount > 0) {
      for (var index = length - tailCount; index < length; index++) {
        hash = ((hash * 131) ^ bytes[index]) & 0x7fffffff;
      }
    }
    return '$length:$hash:${bytes.first}:${bytes.last}';
  }

  String? _pickTextureImagePromptToken({
    required bool sceneIntent,
    required List<String> styleImageTokens,
    required List<String> catalogImageTokens,
    required List<String> sceneImageTokens,
  }) {
    if (sceneIntent) {
      if (styleImageTokens.isNotEmpty) {
        return styleImageTokens.first;
      }
      if (catalogImageTokens.isNotEmpty) {
        return catalogImageTokens.first;
      }
      return null;
    }

    if (sceneImageTokens.isNotEmpty) {
      return sceneImageTokens.first;
    }
    if (styleImageTokens.isNotEmpty) {
      return styleImageTokens.first;
    }
    if (catalogImageTokens.isNotEmpty) {
      return catalogImageTokens.first;
    }
    return null;
  }

  String? _pickTextureStyleImageToken({
    required List<String> preferredTokens,
    required List<String> fallbackTokens,
    required String? imagePromptToken,
  }) {
    final imagePrompt = imagePromptToken?.trim();
    for (final token in preferredTokens) {
      if (token.trim().isEmpty) {
        continue;
      }
      if (imagePrompt == null || token.trim() != imagePrompt) {
        return token;
      }
    }
    for (final token in fallbackTokens) {
      if (token.trim().isEmpty) {
        continue;
      }
      if (imagePrompt == null || token.trim() != imagePrompt) {
        return token;
      }
    }
    return null;
  }

  List<ChatAttachment> _imageAttachments(List<ChatAttachment> attachments) {
    return attachments.where((item) => item.isImage).toList(growable: false);
  }

  List<ChatAttachment> _selectImagesFor3d(
    List<ChatAttachment> images, {
    String prompt = '',
    List<CatalogProduct> catalogProducts = const <CatalogProduct>[],
    bool strictProductMatch = false,
    int? maxImages,
    bool enableRanking = true,
  }) {
    final configuredMax = maxImages ?? config.replicate3dMaxImages;
    final limit = configuredMax < 1
        ? 1
        : (configuredMax > 12 ? 12 : configuredMax);
    if (images.length <= limit || !enableRanking) {
      return images.take(limit).toList(growable: false);
    }

    final catalogCodes = catalogProducts
        .map((item) => item.code.trim().toLowerCase())
        .where((item) => item.isNotEmpty)
        .toSet();
    final lowerPrompt = prompt.toLowerCase();
    final scored =
        images
            .map((item) {
              final score = _scoreImageFor3d(
                item,
                lowerPrompt: lowerPrompt,
                catalogCodes: catalogCodes,
                strictProductMatch: strictProductMatch,
              );
              return (item: item, score: score);
            })
            .toList(growable: false)
          ..sort((a, b) => b.score.compareTo(a.score));

    return scored
        .take(limit)
        .map((entry) => entry.item)
        .toList(growable: false);
  }

  double _scoreImageFor3d(
    ChatAttachment image, {
    required String lowerPrompt,
    required Set<String> catalogCodes,
    required bool strictProductMatch,
  }) {
    var score = 0.0;

    final bytes = image.bytes;
    final decoded = img.decodeImage(bytes);
    if (decoded != null) {
      final width = decoded.width.toDouble();
      final height = decoded.height.toDouble();
      final pixels = width * height;
      if (pixels >= 2000000) {
        score += 26;
      } else if (pixels >= 1000000) {
        score += 20;
      } else if (pixels >= 400000) {
        score += 14;
      } else {
        score += 8;
      }

      final ratio = width > height ? width / height : height / width;
      if (ratio <= 2.4) {
        score += 6;
      }
      if (width >= 1000 && height >= 700) {
        score += 5;
      }
    } else {
      score += 6;
    }

    final name = image.name.toLowerCase();
    if (lowerPrompt.contains('building') || lowerPrompt.contains('house')) {
      if (name.contains('facade') ||
          name.contains('house') ||
          name.contains('building')) {
        score += 8;
      }
    }
    if (name.contains('plan') || name.contains('elevation')) {
      score += 6;
    }

    if (catalogCodes.any(name.contains)) {
      score += strictProductMatch ? 12 : 5;
    }

    if (strictProductMatch &&
        (name.contains('window') ||
            name.contains('door') ||
            name.contains('aluminum'))) {
      score += 8;
    }

    return score;
  }
}
