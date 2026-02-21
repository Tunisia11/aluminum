part of 'model_viewer_pane.dart';

class _MacInlineModelPreview extends StatefulWidget {
  const _MacInlineModelPreview({
    required this.remoteModelUrl,
    required this.localModelPath,
    required this.previewImageUrl,
    required this.statusText,
  });

  final String remoteModelUrl;
  final String? localModelPath;
  final String? previewImageUrl;
  final String statusText;

  @override
  State<_MacInlineModelPreview> createState() => _MacInlineModelPreviewState();
}

class _MacInlineModelPreviewState extends State<_MacInlineModelPreview> {
  WebViewController? _controller;
  bool _isReady = false;
  bool _failed = false;
  String? _errorText;
  Timer? _loadTimeout;

  @override
  void initState() {
    super.initState();
    _setupWebView();
  }

  @override
  void didUpdateWidget(covariant _MacInlineModelPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.remoteModelUrl != widget.remoteModelUrl ||
        oldWidget.localModelPath != widget.localModelPath) {
      _setupWebView();
    }
  }

  @override
  void dispose() {
    _loadTimeout?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
              child: _failed || _controller == null
                  ? _MacFallbackMessage(
                      statusText: _errorText?.isNotEmpty == true
                          ? _errorText!
                          : widget.statusText,
                      previewImageUrl: widget.previewImageUrl,
                    )
                  : Stack(
                      children: <Widget>[
                        WebViewWidget(controller: _controller!),
                        if (!_isReady)
                          const Center(
                            child: SizedBox(
                              width: 28,
                              height: 28,
                              child: CircularProgressIndicator(strokeWidth: 2),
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
                              widget.statusText,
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
            remoteRef: widget.remoteModelUrl,
            localRef: widget.localModelPath,
            localLabel: 'Open local',
            downloadLabel: 'Download GLB',
          ),
        ],
      ),
    );
  }

  Future<void> _setupWebView() async {
    final controller = WebViewController();
    controller.setJavaScriptMode(JavaScriptMode.unrestricted);
    controller.addJavaScriptChannel(
      'ModelBridge',
      onMessageReceived: (message) {
        final raw = message.message.trim();
        if (!mounted) {
          return;
        }
        if (raw == 'loaded') {
          _loadTimeout?.cancel();
          setState(() {
            _isReady = true;
            _failed = false;
            _errorText = null;
          });
          return;
        }
        if (raw.startsWith('error:')) {
          _loadTimeout?.cancel();
          setState(() {
            _failed = true;
            _isReady = false;
            _errorText = 'Model load failed (${raw.substring(6)}).';
          });
        }
      },
    );
    controller.setNavigationDelegate(
      NavigationDelegate(
        onWebResourceError: (_) {
          if (!mounted) {
            return;
          }
          _loadTimeout?.cancel();
          setState(() {
            _failed = true;
            _isReady = false;
            _errorText = 'Web content failed to load for 3D preview.';
          });
        },
        onPageFinished: (_) {
          if (!mounted) {
            return;
          }
          // Wait for model 'load' event instead of assuming page-ready == model-ready.
        },
      ),
    );

    _loadTimeout?.cancel();
    setState(() {
      _controller = controller;
      _failed = false;
      _isReady = false;
      _errorText = null;
    });

    final source = await _resolveSource();
    await controller.loadHtmlString(_buildViewerHtml(source));
    _loadTimeout = Timer(const Duration(seconds: 20), () {
      if (!mounted || _isReady || _failed) {
        return;
      }
      setState(() {
        _failed = true;
        _errorText =
            '3D viewer timed out. Try Open local or Download, then generate again.';
      });
    });
  }

  Future<String> _resolveSource() async {
    final remote = widget.remoteModelUrl.trim();
    if (remote.isNotEmpty) {
      return remote;
    }

    final local = widget.localModelPath?.trim() ?? '';
    if (local.isNotEmpty) {
      final localMime = local.toLowerCase().endsWith('.gltf')
          ? 'model/gltf+json'
          : 'model/gltf-binary';
      final localDataUri = await readLocalFileAsDataUri(
        local,
        mimeType: localMime,
        maxBytes: 140 * 1024 * 1024,
      );
      if (localDataUri != null) {
        return localDataUri;
      }
      return Uri.file(local).toString();
    }
    return '';
  }

  String _buildViewerHtml(String modelUrl) {
    final srcJson = jsonEncode(modelUrl);
    return '''
<!doctype html>
<html lang="en">
  <head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width,initial-scale=1" />
    <style>
      html, body {
        margin: 0;
        padding: 0;
        width: 100%;
        height: 100%;
        background: #f8fbfd;
        overflow: hidden;
      }
      model-viewer {
        width: 100%;
        height: 100%;
        --poster-color: #f8fbfd;
      }
    </style>
    <script type="module" src="https://cdn.jsdelivr.net/npm/@google/model-viewer/dist/model-viewer.min.js"></script>
  </head>
  <body>
    <model-viewer id="viewer" camera-controls auto-rotate exposure="1.0" shadow-intensity="1"></model-viewer>
    <script>
      const src = $srcJson;
      const viewer = document.getElementById('viewer');
      viewer.addEventListener('load', () => {
        if (window.ModelBridge) {
          ModelBridge.postMessage('loaded');
        }
      });
      viewer.addEventListener('error', (e) => {
        if (window.ModelBridge) {
          const reason = (e && e.detail && e.detail.type) ? e.detail.type : 'model';
          ModelBridge.postMessage('error:' + reason);
        }
      });
      window.addEventListener('error', () => {
        if (window.ModelBridge) {
          ModelBridge.postMessage('error:script');
        }
      });
      setTimeout(() => {
        if (!customElements.get('model-viewer') && window.ModelBridge) {
          ModelBridge.postMessage('error:library');
        }
      }, 3500);
      viewer.src = src;
    </script>
  </body>
</html>
''';
  }
}
