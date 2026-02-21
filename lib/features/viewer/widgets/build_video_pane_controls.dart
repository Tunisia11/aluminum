part of 'build_video_pane.dart';

class _VideoOverlayControls extends StatelessWidget {
  const _VideoOverlayControls({
    required this.isPlaying,
    required this.statusText,
    required this.hasLocalPath,
    required this.hasRemoteUrl,
    required this.onTogglePlay,
    required this.onCopy,
    this.onOpenLocal,
    this.onDownload,
  });

  final bool isPlaying;
  final String statusText;
  final bool hasLocalPath;
  final bool hasRemoteUrl;
  final Future<void> Function() onTogglePlay;
  final Future<void> Function() onCopy;
  final VoidCallback? onOpenLocal;
  final VoidCallback? onDownload;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black.withValues(alpha: 0.35),
      padding: const EdgeInsets.all(8),
      child: Row(
        children: <Widget>[
          IconButton(
            onPressed: onTogglePlay,
            icon: Icon(
              isPlaying ? Icons.pause : Icons.play_arrow,
              color: Colors.white,
            ),
          ),
          Expanded(
            child: Text(
              statusText,
              style: const TextStyle(color: Colors.white, fontSize: 12),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          IconButton(
            onPressed: onCopy,
            icon: const Icon(Icons.copy, color: Colors.white, size: 16),
            tooltip: 'Copy path/url',
          ),
          if (hasLocalPath)
            IconButton(
              onPressed: onOpenLocal,
              icon: const Icon(
                Icons.folder_open,
                color: Colors.white,
                size: 17,
              ),
              tooltip: 'Open local',
            ),
          if (hasRemoteUrl)
            IconButton(
              onPressed: onDownload,
              icon: const Icon(Icons.download, color: Colors.white, size: 17),
              tooltip: 'Download',
            ),
        ],
      ),
    );
  }
}
