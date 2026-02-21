import 'dart:convert';
import 'dart:async';

import 'package:aluminum/core/utils/local_data_uri.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

part 'model_viewer_pane_mac.dart';
part 'model_viewer_pane_support.dart';
part 'model_viewer_pane_common.dart';

class ModelViewerPane extends StatelessWidget {
  const ModelViewerPane({
    required this.modelUrl,
    required this.statusText,
    this.localModelPath,
    this.previewImageUrl,
    super.key,
  });

  final String? modelUrl;
  final String? localModelPath;
  final String? previewImageUrl;
  final String statusText;

  @override
  Widget build(BuildContext context) {
    final remote = modelUrl?.trim() ?? '';
    final local = localModelPath?.trim() ?? '';
    final hasRemote = remote.isNotEmpty;
    final hasLocal = local.isNotEmpty;
    if (!hasRemote && !hasLocal) {
      return _Placeholder(
        title: 'No 3D model yet',
        subtitle: statusText,
        icon: Icons.view_in_ar,
      );
    }

    if (kIsWeb && !hasRemote && hasLocal) {
      return _WebLocalPreviewPane(statusText: statusText, localRef: local);
    }

    final sourceRef = _primaryPreviewRef(remote: remote, local: local);
    final ext = _extensionOf(sourceRef);
    final canInline = ext == 'glb' || ext == 'gltf';

    if (!canInline) {
      return _UnsupportedFormatPane(
        statusText: statusText,
        extension: ext.isEmpty ? 'unknown' : ext,
        remoteRef: hasRemote ? remote : null,
        localRef: hasLocal ? local : null,
      );
    }

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.macOS) {
      return _MacInlineModelPreview(
        remoteModelUrl: remote,
        localModelPath: localModelPath,
        previewImageUrl: previewImageUrl,
        statusText: statusText,
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF8FBFD),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFD5E4EC)),
      ),
      child: Column(
        children: <Widget>[
          Expanded(
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(12),
              ),
              child: Stack(
                children: <Widget>[
                  ModelViewer(
                    src: sourceRef,
                    alt: 'Generated house model',
                    cameraControls: true,
                    autoRotate: true,
                    disableZoom: false,
                    backgroundColor: const Color(0xFFF8FBFD),
                    loading: Loading.eager,
                  ),
                  Positioned(
                    left: 10,
                    top: 10,
                    child: _ModelSourceChip(
                      label:
                          '${ext.toUpperCase()} ${hasRemote ? 'URL' : 'LOCAL'}',
                    ),
                  ),
                  Positioned(
                    left: 10,
                    right: 10,
                    bottom: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        statusText,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          _ReferenceActions(
            remoteRef: hasRemote ? remote : '',
            localRef: localModelPath,
            localLabel: 'Open local',
            downloadLabel: 'Download GLB',
          ),
        ],
      ),
    );
  }

  String _extensionOf(String ref) {
    final normalized = ref.trim().toLowerCase();
    if (normalized.isEmpty) {
      return '';
    }
    final path = Uri.tryParse(normalized)?.path ?? normalized;
    final dot = path.lastIndexOf('.');
    if (dot < 0 || dot == path.length - 1) {
      return '';
    }
    return path.substring(dot + 1);
  }

  String _primaryPreviewRef({required String remote, required String local}) {
    if (kIsWeb) {
      return remote;
    }

    if (defaultTargetPlatform == TargetPlatform.macOS &&
        remote.trim().isNotEmpty) {
      // macOS inline webview is more reliable with HTTPS sources.
      return remote;
    }

    if (local.trim().isNotEmpty) {
      return Uri.file(local).toString();
    }
    return remote;
  }
}
