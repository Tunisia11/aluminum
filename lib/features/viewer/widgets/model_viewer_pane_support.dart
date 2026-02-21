part of 'model_viewer_pane.dart';

class _WebLocalPreviewPane extends StatelessWidget {
  const _WebLocalPreviewPane({
    required this.statusText,
    required this.localRef,
  });

  final String statusText;
  final String localRef;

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
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    const Icon(
                      Icons.language,
                      size: 34,
                      color: Color(0xFF6E8798),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Browser cannot inline-preview local model files.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF214457),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      statusText,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF526D7D),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Run macOS app for local preview, or generate again to use a remote URL.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 11, color: Color(0xFF5D798B)),
                    ),
                  ],
                ),
              ),
            ),
          ),
          _ReferenceActions(
            remoteRef: '',
            localRef: localRef,
            localLabel: 'Open local',
            downloadLabel: 'Download file',
          ),
        ],
      ),
    );
  }
}

class _UnsupportedFormatPane extends StatelessWidget {
  const _UnsupportedFormatPane({
    required this.statusText,
    required this.extension,
    required this.remoteRef,
    required this.localRef,
  });

  final String statusText;
  final String extension;
  final String? remoteRef;
  final String? localRef;

  @override
  Widget build(BuildContext context) {
    final ref = (remoteRef?.trim().isNotEmpty ?? false)
        ? remoteRef!
        : (localRef ?? '');
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF8FBFD),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFD5E4EC)),
      ),
      child: Column(
        children: <Widget>[
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    const Icon(
                      Icons.dataset_linked_outlined,
                      size: 36,
                      color: Color(0xFF6E8798),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      '3D format .$extension is not inline previewable.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF214457),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      statusText,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF526D7D),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Use Open local or Download below. The generator will try GLB conversion automatically on next runs.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 11, color: Color(0xFF5D798B)),
                    ),
                  ],
                ),
              ),
            ),
          ),
          _ReferenceActions(
            remoteRef: ref,
            localRef: localRef,
            localLabel: 'Open local',
            downloadLabel: 'Download file',
          ),
        ],
      ),
    );
  }
}

class _MacFallbackMessage extends StatelessWidget {
  const _MacFallbackMessage({
    required this.statusText,
    required this.previewImageUrl,
  });

  final String statusText;
  final String? previewImageUrl;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFF8FBFD),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Icon(Icons.view_in_ar, size: 34, color: Color(0xFF6E8798)),
              const SizedBox(height: 8),
              const Text(
                'Inline 3D preview unavailable',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF214457),
                ),
              ),
              if (previewImageUrl != null &&
                  previewImageUrl!.trim().isNotEmpty) ...<Widget>[
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    previewImageUrl!,
                    width: 220,
                    height: 140,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
              ],
              const SizedBox(height: 6),
              Text(
                statusText,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, color: Color(0xFF526D7D)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
