import 'package:aluminum/core/utils/local_data_uri.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';
import 'package:webview_flutter/webview_flutter.dart';

part 'build_video_pane_controls.dart';
part 'build_video_pane_placeholder.dart';
part 'build_video_pane_mac_fallback.dart';

class BuildVideoPane extends StatefulWidget {
  const BuildVideoPane({
    required this.videoUrl,
    required this.statusText,
    this.localVideoPath,
    super.key,
  });

  final String? videoUrl;
  final String? localVideoPath;
  final String statusText;

  @override
  State<BuildVideoPane> createState() => _BuildVideoPaneState();
}

class _BuildVideoPaneState extends State<BuildVideoPane> {
  VideoPlayerController? _controller;
  String? _activeSourceId;
  bool _isInitializing = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _syncController();
  }

  @override
  void didUpdateWidget(covariant BuildVideoPane oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.videoUrl != widget.videoUrl ||
        oldWidget.localVideoPath != widget.localVideoPath) {
      _syncController();
    }
  }

  @override
  void dispose() {
    _disposeController();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_hasAnySource) {
      return _VideoPlaceholder(
        title: 'No build video yet',
        subtitle: widget.statusText,
      );
    }

    if (_isInitializing) {
      return _VideoPlaceholder(
        title: 'Preparing video...',
        subtitle: widget.statusText,
        loading: true,
      );
    }

    if (_error != null) {
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.macOS) {
        return _MacHtmlVideoFallback(
          localVideoPath: widget.localVideoPath,
          videoUrl: widget.videoUrl,
          statusText: _error!,
        );
      }
      return _VideoPlaceholder(title: 'Video unavailable', subtitle: _error!);
    }

    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      return _VideoPlaceholder(
        title: 'Video unavailable',
        subtitle: widget.statusText,
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: <Widget>[
          Container(color: Colors.black),
          Center(
            child: AspectRatio(
              aspectRatio: controller.value.aspectRatio,
              child: VideoPlayer(controller),
            ),
          ),
          _VideoOverlayControls(
            isPlaying: controller.value.isPlaying,
            statusText: widget.statusText,
            hasLocalPath: _hasLocalPath,
            hasRemoteUrl: _hasRemoteUrl,
            onTogglePlay: _togglePlay,
            onCopy: () async {
              final ref = _preferredRef;
              if (ref == null || ref.isEmpty) {
                return;
              }
              await Clipboard.setData(ClipboardData(text: ref));
            },
            onOpenLocal: _hasLocalPath
                ? () => _launchRef(
                    context,
                    widget.localVideoPath!,
                    failure: 'Could not open local video.',
                  )
                : null,
            onDownload: _hasRemoteUrl
                ? () => _launchRef(
                    context,
                    widget.videoUrl!,
                    failure: 'Could not open download URL.',
                  )
                : null,
          ),
        ],
      ),
    );
  }

  bool get _hasRemoteUrl =>
      widget.videoUrl != null && widget.videoUrl!.trim().isNotEmpty;

  bool get _hasLocalPath =>
      widget.localVideoPath != null && widget.localVideoPath!.trim().isNotEmpty;

  bool get _hasAnySource => _hasLocalPath || _hasRemoteUrl;

  String? get _preferredRef {
    if (_hasLocalPath) {
      return widget.localVideoPath!.trim();
    }
    if (_hasRemoteUrl) {
      return widget.videoUrl!.trim();
    }
    return null;
  }

  String get _sourceId {
    final local = widget.localVideoPath?.trim() ?? '';
    final remote = widget.videoUrl?.trim() ?? '';
    return '$local|$remote';
  }

  Future<void> _syncController() async {
    if (!_hasAnySource) {
      _activeSourceId = null;
      _error = null;
      _isInitializing = false;
      _disposeController();
      _setStateSafe();
      return;
    }

    final nextSourceId = _sourceId;
    if (_activeSourceId == nextSourceId && _controller != null) {
      return;
    }

    _disposeController();

    _activeSourceId = nextSourceId;
    _isInitializing = true;
    _error = null;
    _setStateSafe();

    VideoPlayerController? controller;

    if (!kIsWeb && _hasLocalPath) {
      final localUri = Uri.file(widget.localVideoPath!.trim());
      final localController = VideoPlayerController.contentUri(localUri);
      final ok = await _tryInitialize(localController);
      if (ok) {
        controller = localController;
      }
    }

    if (controller == null && _hasRemoteUrl) {
      final remoteController = VideoPlayerController.networkUrl(
        Uri.parse(widget.videoUrl!.trim()),
      );
      final ok = await _tryInitialize(remoteController);
      if (ok) {
        controller = remoteController;
      }
    }

    if (!mounted) {
      await controller?.dispose();
      return;
    }

    if (controller == null) {
      _controller = null;
      _isInitializing = false;
      _error = 'Could not load video from local or remote source.';
      _setStateSafe();
      return;
    }

    _controller = controller;
    _isInitializing = false;
    _setStateSafe();
  }

  Future<bool> _tryInitialize(VideoPlayerController controller) async {
    try {
      await controller.initialize();
      await controller.setLooping(true);
      await controller.play();
      return true;
    } catch (_) {
      await controller.dispose();
      return false;
    }
  }

  Future<void> _togglePlay() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      return;
    }

    if (controller.value.isPlaying) {
      await controller.pause();
    } else {
      await controller.play();
    }

    _setStateSafe();
  }

  Future<void> _launchRef(
    BuildContext context,
    String rawRef, {
    required String failure,
  }) async {
    final uri = _toUri(rawRef);
    if (uri == null) {
      _toast(context, failure);
      return;
    }
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      _toast(context, failure);
    }
  }

  Uri? _toUri(String value) {
    final ref = value.trim();
    if (ref.isEmpty) {
      return null;
    }
    if (ref.startsWith('http://') ||
        ref.startsWith('https://') ||
        ref.startsWith('file://')) {
      return Uri.tryParse(ref);
    }
    if (ref.startsWith('/')) {
      return Uri.file(ref);
    }
    return Uri.tryParse(ref);
  }

  void _toast(BuildContext context, String message) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger?.showSnackBar(SnackBar(content: Text(message)));
  }

  void _disposeController() {
    final controller = _controller;
    _controller = null;
    controller?.dispose();
  }

  void _setStateSafe([VoidCallback? callback]) {
    if (!mounted) {
      return;
    }
    setState(callback ?? () {});
  }
}
