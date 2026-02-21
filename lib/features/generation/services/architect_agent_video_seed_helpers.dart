part of 'architect_agent.dart';

extension ArchitectAgentVideoSeedHelpers on ArchitectAgent {
  String _buildConstructionSeedImageDataUri({
    required ChatAttachment? referenceImage,
    required String? endFrameImage,
  }) {
    final referenceBytes =
        _tryResolveVideoReferenceBytes(referenceImage, endFrameImage) ??
        Uint8List(0);
    if (referenceBytes.isNotEmpty) {
      final derived = _buildDerivedConstructionSeed(referenceBytes);
      if (derived != null) {
        return derived;
      }
    }
    return _buildGenericFoundationSeedImageDataUri();
  }

  Uint8List? _tryResolveVideoReferenceBytes(
    ChatAttachment? referenceImage,
    String? endFrameImage,
  ) {
    if (referenceImage != null &&
        referenceImage.isImage &&
        referenceImage.bytes.isNotEmpty) {
      return referenceImage.bytes;
    }
    final source = endFrameImage?.trim() ?? '';
    if (!source.toLowerCase().startsWith('data:image/')) {
      return null;
    }
    final comma = source.indexOf(',');
    if (comma <= 0 || comma >= source.length - 1) {
      return null;
    }
    try {
      return Uint8List.fromList(base64Decode(source.substring(comma + 1)));
    } catch (_) {
      return null;
    }
  }

  String? _buildDerivedConstructionSeed(Uint8List referenceBytes) {
    final decoded = img.decodeImage(referenceBytes);
    if (decoded == null) {
      return null;
    }

    const targetWidth = 1024;
    const targetHeight = 576;
    final fitted = _fitCoverImage(decoded, targetWidth, targetHeight);
    final source = fitted;
    final canvas = img.Image(width: targetWidth, height: targetHeight);

    final luma = List<int>.filled(targetWidth * targetHeight, 0);
    final edges = List<bool>.filled(targetWidth * targetHeight, false);
    var minEdgeX = targetWidth;
    var minEdgeY = targetHeight;
    var maxEdgeX = 0;
    var maxEdgeY = 0;
    var edgeCount = 0;

    for (var y = 0; y < targetHeight; y++) {
      for (var x = 0; x < targetWidth; x++) {
        final p = source.getPixel(x, y);
        final r = p.r.toInt();
        final g = p.g.toInt();
        final b = p.b.toInt();
        final lum = ((r * 299) + (g * 587) + (b * 114)) ~/ 1000;
        luma[(y * targetWidth) + x] = lum;
      }
    }

    for (var y = 0; y < targetHeight - 1; y++) {
      for (var x = 0; x < targetWidth - 1; x++) {
        final index = (y * targetWidth) + x;
        final lum = luma[index];
        final diff =
            (lum - luma[index + 1]).abs() +
            (lum - luma[index + targetWidth]).abs();
        if (diff > 34) {
          edges[index] = true;
          edgeCount++;
          if (x < minEdgeX) {
            minEdgeX = x;
          }
          if (y < minEdgeY) {
            minEdgeY = y;
          }
          if (x > maxEdgeX) {
            maxEdgeX = x;
          }
          if (y > maxEdgeY) {
            maxEdgeY = y;
          }
        }
      }
    }

    if (edgeCount < 900) {
      minEdgeX = (targetWidth * 0.20).round();
      maxEdgeX = (targetWidth * 0.80).round();
      minEdgeY = (targetHeight * 0.28).round();
      maxEdgeY = (targetHeight * 0.78).round();
    } else {
      minEdgeX = _clampInt(minEdgeX - 24, 0, targetWidth - 1);
      maxEdgeX = _clampInt(maxEdgeX + 24, 0, targetWidth - 1);
      minEdgeY = _clampInt(minEdgeY - 20, 0, targetHeight - 1);
      maxEdgeY = _clampInt(maxEdgeY + 18, 0, targetHeight - 1);
    }

    final horizon = _clampInt((targetHeight * 0.64).round(), 0, targetHeight);
    for (var y = 0; y < targetHeight; y++) {
      if (y < horizon) {
        final t = y / horizon;
        final r = (198 - (28 * t)).round();
        final g = (214 - (34 * t)).round();
        final b = (229 - (40 * t)).round();
        img.drawLine(
          canvas,
          x1: 0,
          y1: y,
          x2: targetWidth - 1,
          y2: y,
          color: img.ColorRgb8(r, g, b),
        );
      } else {
        final t =
            (y - horizon) / (targetHeight - horizon).clamp(1, targetHeight);
        final r = (162 - (22 * t)).round();
        final g = (150 - (20 * t)).round();
        final b = (129 - (18 * t)).round();
        img.drawLine(
          canvas,
          x1: 0,
          y1: y,
          x2: targetWidth - 1,
          y2: y,
          color: img.ColorRgb8(r, g, b),
        );
      }
    }

    final slabTop = _clampInt((maxEdgeY * 0.90).round(), 0, targetHeight - 1);
    final slabBottom = _clampInt(slabTop + 84, slabTop + 1, targetHeight - 1);
    img.fillRect(
      canvas,
      x1: minEdgeX,
      y1: slabTop,
      x2: maxEdgeX,
      y2: slabBottom,
      color: img.ColorRgb8(175, 181, 188),
    );
    img.drawRect(
      canvas,
      x1: minEdgeX,
      y1: slabTop,
      x2: maxEdgeX,
      y2: slabBottom,
      color: img.ColorRgb8(74, 84, 98),
      thickness: 4,
    );

    for (var x = minEdgeX + 30; x < maxEdgeX; x += 44) {
      img.drawLine(
        canvas,
        x1: x,
        y1: slabTop + 2,
        x2: x,
        y2: slabBottom - 2,
        color: img.ColorRgb8(124, 136, 151),
      );
    }
    for (var y = slabTop + 22; y < slabBottom; y += 22) {
      img.drawLine(
        canvas,
        x1: minEdgeX + 2,
        y1: y,
        x2: maxEdgeX - 2,
        y2: y,
        color: img.ColorRgb8(124, 136, 151),
      );
    }

    final scaffoldLeft = _clampInt(minEdgeX - 36, 0, targetWidth - 1);
    final scaffoldRight = _clampInt(maxEdgeX + 36, 0, targetWidth - 1);
    final scaffoldTop = _clampInt(minEdgeY - 26, 0, targetHeight - 1);
    final scaffoldBottom = _clampInt(slabTop - 14, 0, targetHeight - 1);

    img.drawRect(
      canvas,
      x1: scaffoldLeft,
      y1: scaffoldTop,
      x2: scaffoldRight,
      y2: scaffoldBottom,
      color: img.ColorRgb8(72, 89, 112),
      thickness: 3,
    );
    for (var x = scaffoldLeft + 28; x < scaffoldRight; x += 28) {
      img.drawLine(
        canvas,
        x1: x,
        y1: scaffoldTop,
        x2: x,
        y2: scaffoldBottom,
        color: img.ColorRgb8(95, 116, 144),
      );
    }
    for (var y = scaffoldTop + 26; y < scaffoldBottom; y += 26) {
      img.drawLine(
        canvas,
        x1: scaffoldLeft,
        y1: y,
        x2: scaffoldRight,
        y2: y,
        color: img.ColorRgb8(95, 116, 144),
      );
    }

    for (var y = minEdgeY; y <= maxEdgeY; y += 4) {
      for (var x = minEdgeX; x <= maxEdgeX; x += 4) {
        final index = (y * targetWidth) + x;
        if (index >= 0 && index < edges.length && edges[index]) {
          canvas.setPixelRgba(x, y, 38, 56, 79, 255);
        }
      }
    }

    _drawConstructionCrew(
      canvas,
      left: minEdgeX,
      right: maxEdgeX,
      baselineY: slabBottom,
    );
    _drawTowerCrane(
      canvas,
      x: _clampInt(minEdgeX - 64, 28, targetWidth - 28),
      baseY: slabBottom,
      mastTopY: _clampInt(minEdgeY - 80, 18, targetHeight - 1),
      armRightX: _clampInt(
        minEdgeX + ((maxEdgeX - minEdgeX) ~/ 2),
        0,
        targetWidth - 1,
      ),
    );
    _drawTowerCrane(
      canvas,
      x: _clampInt(maxEdgeX + 48, 28, targetWidth - 28),
      baseY: slabBottom,
      mastTopY: _clampInt(minEdgeY - 64, 18, targetHeight - 1),
      armRightX: _clampInt(maxEdgeX + 120, 0, targetWidth - 1),
    );

    _drawAssemblyBlocks(
      canvas,
      left: minEdgeX,
      top: _clampInt(minEdgeY - 22, 0, targetHeight - 1),
      right: maxEdgeX,
    );

    final bytes = img.encodePng(canvas, level: 6);
    return 'data:image/png;base64,${base64Encode(bytes)}';
  }

  int _clampInt(int value, int min, int max) {
    if (value < min) {
      return min;
    }
    if (value > max) {
      return max;
    }
    return value;
  }

  void _drawConstructionCrew(
    img.Image canvas, {
    required int left,
    required int right,
    required int baselineY,
  }) {
    final bodyColor = img.ColorRgb8(224, 146, 57);
    final frameColor = img.ColorRgb8(32, 49, 69);
    final spacing = ((right - left) / 5).round().clamp(26, 90);
    var x = left + spacing;
    while (x < right - spacing) {
      final headY = baselineY - 36;
      final bodyY = baselineY - 12;
      img.drawLine(
        canvas,
        x1: x,
        y1: headY + 8,
        x2: x,
        y2: bodyY,
        color: bodyColor,
        thickness: 3,
      );
      img.fillRect(
        canvas,
        x1: x - 4,
        y1: headY,
        x2: x + 4,
        y2: headY + 6,
        color: img.ColorRgb8(245, 198, 118),
      );
      img.drawLine(
        canvas,
        x1: x - 8,
        y1: headY + 14,
        x2: x + 8,
        y2: headY + 12,
        color: bodyColor,
        thickness: 2,
      );
      img.drawLine(
        canvas,
        x1: x,
        y1: bodyY,
        x2: x - 7,
        y2: baselineY,
        color: frameColor,
        thickness: 2,
      );
      img.drawLine(
        canvas,
        x1: x,
        y1: bodyY,
        x2: x + 7,
        y2: baselineY,
        color: frameColor,
        thickness: 2,
      );
      x += spacing;
    }
  }

  void _drawTowerCrane(
    img.Image canvas, {
    required int x,
    required int baseY,
    required int mastTopY,
    required int armRightX,
  }) {
    final mastColor = img.ColorRgb8(194, 167, 84);
    final lineColor = img.ColorRgb8(95, 79, 38);

    img.drawLine(
      canvas,
      x1: x,
      y1: baseY,
      x2: x,
      y2: mastTopY,
      color: mastColor,
      thickness: 5,
    );
    for (var y = mastTopY + 10; y < baseY; y += 18) {
      img.drawLine(
        canvas,
        x1: x - 7,
        y1: y,
        x2: x + 7,
        y2: y + 10,
        color: lineColor,
      );
      img.drawLine(
        canvas,
        x1: x + 7,
        y1: y,
        x2: x - 7,
        y2: y + 10,
        color: lineColor,
      );
    }

    final armY = mastTopY + 10;
    img.drawLine(
      canvas,
      x1: x,
      y1: armY,
      x2: armRightX,
      y2: armY - 4,
      color: mastColor,
      thickness: 4,
    );
    final hookX = _clampInt((x + armRightX) ~/ 2, 0, canvas.width - 1);
    img.drawLine(
      canvas,
      x1: hookX,
      y1: armY - 2,
      x2: hookX,
      y2: armY + 36,
      color: lineColor,
      thickness: 2,
    );
    img.fillRect(
      canvas,
      x1: hookX - 6,
      y1: armY + 34,
      x2: hookX + 6,
      y2: armY + 43,
      color: img.ColorRgb8(156, 112, 64),
    );
  }

  void _drawAssemblyBlocks(
    img.Image canvas, {
    required int left,
    required int top,
    required int right,
  }) {
    final blockColor = img.ColorRgb8(168, 182, 205);
    final edgeColor = img.ColorRgb8(66, 83, 109);
    final width = right - left;
    if (width < 80) {
      return;
    }
    final blockCount = (width / 90).round().clamp(3, 8);
    final step = (width / blockCount).round();
    for (var i = 0; i < blockCount; i++) {
      final x1 = left + (i * step) + 8;
      final x2 = _clampInt(x1 + 34, 0, canvas.width - 1);
      final y1 = _clampInt(top - ((i % 2) * 10), 0, canvas.height - 1);
      final y2 = _clampInt(y1 + 20, y1 + 1, canvas.height - 1);
      img.fillRect(canvas, x1: x1, y1: y1, x2: x2, y2: y2, color: blockColor);
      img.drawRect(canvas, x1: x1, y1: y1, x2: x2, y2: y2, color: edgeColor);
    }
  }

  img.Image _fitCoverImage(img.Image source, int width, int height) {
    final srcRatio = source.width / source.height;
    final dstRatio = width / height;
    if (srcRatio > dstRatio) {
      final scaledHeight = height;
      final scaledWidth = (scaledHeight * srcRatio).round();
      final resized = img.copyResize(
        source,
        width: scaledWidth,
        height: scaledHeight,
      );
      final left = ((scaledWidth - width) / 2).round();
      return img.copyCrop(resized, x: left, y: 0, width: width, height: height);
    }

    final scaledWidth = width;
    final scaledHeight = (scaledWidth / srcRatio).round();
    final resized = img.copyResize(
      source,
      width: scaledWidth,
      height: scaledHeight,
    );
    final top = ((scaledHeight - height) / 2).round();
    return img.copyCrop(resized, x: 0, y: top, width: width, height: height);
  }

  String _buildGenericFoundationSeedImageDataUri() {
    final canvas = img.Image(width: 1024, height: 576);

    for (var y = 0; y < canvas.height; y++) {
      final t = y / canvas.height;
      final sky = img.ColorRgb8(
        (210 - (30 * t)).round(),
        (223 - (40 * t)).round(),
        (233 - (45 * t)).round(),
      );
      img.drawLine(
        canvas,
        x1: 0,
        y1: y,
        x2: canvas.width - 1,
        y2: y,
        color: sky,
      );
    }

    final groundTop = (canvas.height * 0.58).round();
    img.fillRect(
      canvas,
      x1: 0,
      y1: groundTop,
      x2: canvas.width - 1,
      y2: canvas.height - 1,
      color: img.ColorRgb8(143, 129, 108),
    );

    final slabLeft = (canvas.width * 0.19).round();
    final slabTop = (canvas.height * 0.61).round();
    final slabRight = (canvas.width * 0.81).round();
    final slabBottom = (canvas.height * 0.84).round();
    img.fillRect(
      canvas,
      x1: slabLeft,
      y1: slabTop,
      x2: slabRight,
      y2: slabBottom,
      color: img.ColorRgb8(172, 176, 180),
    );
    img.drawRect(
      canvas,
      x1: slabLeft,
      y1: slabTop,
      x2: slabRight,
      y2: slabBottom,
      color: img.ColorRgb8(74, 79, 85),
      thickness: 4,
    );

    for (var x = slabLeft + 30; x < slabRight; x += 46) {
      img.drawLine(
        canvas,
        x1: x,
        y1: slabTop,
        x2: x,
        y2: slabBottom,
        color: img.ColorRgb8(124, 130, 136),
      );
    }
    for (var y = slabTop + 30; y < slabBottom; y += 38) {
      img.drawLine(
        canvas,
        x1: slabLeft,
        y1: y,
        x2: slabRight,
        y2: y,
        color: img.ColorRgb8(124, 130, 136),
      );
    }

    final bytes = img.encodePng(canvas, level: 6);
    return 'data:image/png;base64,${base64Encode(bytes)}';
  }
}
