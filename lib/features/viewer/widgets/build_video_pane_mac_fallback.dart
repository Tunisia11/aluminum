part of 'build_video_pane.dart';

class _MacHtmlVideoFallback extends StatefulWidget {
  const _MacHtmlVideoFallback({
    required this.localVideoPath,
    required this.videoUrl,
    required this.statusText,
  });

  final String? localVideoPath;
  final String? videoUrl;
  final String statusText;

  @override
  State<_MacHtmlVideoFallback> createState() => _MacHtmlVideoFallbackState();
}

class _MacHtmlVideoFallbackState extends State<_MacHtmlVideoFallback> {
  WebViewController? _controller;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _setup();
  }

  @override
  void didUpdateWidget(covariant _MacHtmlVideoFallback oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.localVideoPath != widget.localVideoPath ||
        oldWidget.videoUrl != widget.videoUrl) {
      _setup();
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (controller == null) {
      return _VideoPlaceholder(
        title: 'Video unavailable',
        subtitle: widget.statusText,
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Stack(
        children: <Widget>[
          WebViewWidget(controller: controller),
          if (_loading)
            const Center(
              child: SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _setup() async {
    final source = await _resolveSource();
    if (source == null || source.isEmpty) {
      if (!mounted) {
        return;
      }
      setState(() {
        _controller = null;
      });
      return;
    }

    final controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF071A28))
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) {
            if (mounted) {
              setState(() {
                _loading = false;
              });
            }
          },
        ),
      );

    final html = _buildHtml(source);
    await controller.loadHtmlString(html);

    if (!mounted) {
      return;
    }
    setState(() {
      _controller = controller;
      _loading = true;
    });
  }

  Future<String?> _resolveSource() async {
    final local = widget.localVideoPath?.trim() ?? '';
    if (local.isNotEmpty) {
      final dataUri = await readLocalFileAsDataUri(
        local,
        mimeType: 'video/mp4',
        maxBytes: 80 * 1024 * 1024,
      );
      if (dataUri != null) {
        return dataUri;
      }
      return Uri.file(local).toString();
    }

    final remote = widget.videoUrl?.trim() ?? '';
    if (remote.isNotEmpty) {
      return remote;
    }
    return null;
  }

  String _buildHtml(String source) {
    final escapedSource = source
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&#39;');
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
        background: #071a28;
      }
      video {
        width: 100%;
        height: 100%;
        object-fit: contain;
        background: #071a28;
      }
    </style>
  </head>
  <body>
    <video controls autoplay loop muted playsinline src="$escapedSource"></video>
  </body>
</html>
''';
  }
}
