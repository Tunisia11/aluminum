part of 'model_viewer_pane.dart';

class _ReferenceActions extends StatelessWidget {
  const _ReferenceActions({
    required this.remoteRef,
    required this.localRef,
    required this.localLabel,
    required this.downloadLabel,
  });

  final String remoteRef;
  final String? localRef;
  final String localLabel;
  final String downloadLabel;

  @override
  Widget build(BuildContext context) {
    final resolved = _resolvedReference;
    final hasRemote = remoteRef.trim().isNotEmpty;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              resolved,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, color: Color(0xFF4E6A7B)),
            ),
          ),
          IconButton(
            tooltip: 'Copy path/url',
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: resolved));
            },
            icon: const Icon(Icons.copy, size: 16),
          ),
          if (localRef != null && localRef!.trim().isNotEmpty)
            IconButton(
              tooltip: localLabel,
              onPressed: () => _launchRef(
                context,
                localRef!,
                failure: 'Could not open local file.',
              ),
              icon: const Icon(Icons.folder_open, size: 17),
            ),
          if (hasRemote)
            IconButton(
              tooltip: downloadLabel,
              onPressed: () => _launchRef(
                context,
                remoteRef,
                failure: 'Could not open download URL.',
              ),
              icon: const Icon(Icons.download, size: 17),
            ),
        ],
      ),
    );
  }

  String get _resolvedReference {
    final local = localRef?.trim();
    if (local != null && local.isNotEmpty) {
      return local;
    }
    final remote = remoteRef.trim();
    if (remote.isNotEmpty) {
      return remote;
    }
    return '-';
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
}

class _ModelSourceChip extends StatelessWidget {
  const _ModelSourceChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  final String title;
  final String subtitle;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxHeight < 140;
        return Container(
          decoration: BoxDecoration(
            color: const Color(0xFFF8FBFD),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFD5E4EC)),
          ),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: compact
                  ? Icon(icon, size: 28, color: const Color(0xFF6E8798))
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(icon, size: 38, color: const Color(0xFF6E8798)),
                        const SizedBox(height: 8),
                        Text(
                          title,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          subtitle,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: const Color(0xFF587185)),
                        ),
                      ],
                    ),
            ),
          ),
        );
      },
    );
  }
}
