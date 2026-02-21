import 'package:aluminum/features/generation/models/generation_history_entry.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

class OutputHistoryPane extends StatelessWidget {
  const OutputHistoryPane({
    required this.entries,
    this.showComparison = true,
    super.key,
  });

  final List<GenerationHistoryEntry> entries;
  final bool showComparison;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) {
      return Container(
        decoration: BoxDecoration(
          color: const Color(0xFFF8FBFD),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFD5E4EC)),
        ),
        child: const Center(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'No saved outputs yet. Generate once and history will appear here.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFF5E788A), fontSize: 12),
            ),
          ),
        ),
      );
    }

    final hasComparison = showComparison && entries.length > 1;

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF8FBFD),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFD5E4EC)),
      ),
      child: CustomScrollView(
        slivers: <Widget>[
          if (hasComparison) ...<Widget>[
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 6),
              sliver: SliverToBoxAdapter(
                child: _buildComparisonCard(entries[0], entries[1]),
              ),
            ),
            const SliverToBoxAdapter(
              child: Divider(height: 1, color: Color(0xFFD5E4EC)),
            ),
          ],
          SliverPadding(
            padding: const EdgeInsets.all(10),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final itemIndex = index ~/ 2;
                  if (index.isOdd) {
                    return const SizedBox(height: 8);
                  }
                  final item = entries[itemIndex];
                  final modelRef =
                      (item.modelLocalPath?.trim().isNotEmpty ?? false)
                      ? item.modelLocalPath!
                      : item.modelUrl;
                  final hasVideo =
                      item.videoUrl != null && item.videoUrl!.trim().isNotEmpty;
                  final videoRef =
                      (item.videoLocalPath?.trim().isNotEmpty ?? false)
                      ? item.videoLocalPath!
                      : item.videoUrl;

                  return Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFD8E6EE)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          item.prompt,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1E3F52),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _formatDate(item.createdAt),
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF5C778A),
                          ),
                        ),
                        finalMetadataRow(item),
                        const SizedBox(height: 8),
                        _pathRow(
                          label: 'Model',
                          value: modelRef,
                          onCopy: () => _copy(modelRef),
                          onOpenLocal:
                              (item.modelLocalPath?.trim().isNotEmpty ?? false)
                              ? () => _open(item.modelLocalPath!)
                              : null,
                          onDownload: item.modelUrl.trim().isNotEmpty
                              ? () => _open(item.modelUrl)
                              : null,
                        ),
                        if (hasVideo && videoRef != null) ...<Widget>[
                          const SizedBox(height: 6),
                          _pathRow(
                            label: 'Video',
                            value: videoRef,
                            onCopy: () => _copy(videoRef),
                            onOpenLocal:
                                (item.videoLocalPath?.trim().isNotEmpty ?? false)
                                ? () => _open(item.videoLocalPath!)
                                : null,
                            onDownload:
                                (item.videoUrl?.trim().isNotEmpty ?? false)
                                ? () => _open(item.videoUrl!)
                                : null,
                          ),
                        ],
                      ],
                    ),
                  );
                },
                childCount: entries.length * 2 - (entries.isEmpty ? 0 : 1),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget finalMetadataRow(GenerationHistoryEntry item) {
    final chips = <String>[];
    if (item.modelProvider != null && item.modelProvider!.trim().isNotEmpty) {
      chips.add('3D: ${item.modelProvider}');
    }
    if (item.modelEngine != null && item.modelEngine!.trim().isNotEmpty) {
      chips.add(item.modelEngine!);
    }
    if (item.inputImageCount != null || item.selectedImageCount != null) {
      final selected = item.selectedImageCount ?? item.inputImageCount ?? 0;
      final input = item.inputImageCount ?? selected;
      chips.add('refs $selected/$input');
    }
    if (item.videoProvider != null && item.videoProvider!.trim().isNotEmpty) {
      chips.add('Video: ${item.videoProvider}');
    }
    if (item.videoDurationSeconds != null) {
      chips.add('${item.videoDurationSeconds}s');
    }

    if (chips.isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        children: chips
            .map(
              (label) => Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFEDF4F9),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: const Color(0xFFD2E2ED)),
                ),
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF406276),
                  ),
                ),
              ),
            )
            .toList(growable: false),
      ),
    );
  }

  Widget _buildComparisonCard(
    GenerationHistoryEntry latest,
    GenerationHistoryEntry previous,
  ) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFD8E6EE)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text(
            'Latest vs Previous',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Color(0xFF20465C),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Expanded(
                child: _comparisonTile(title: 'Latest', entry: latest),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _comparisonTile(title: 'Previous', entry: previous),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _comparisonTile({
    required String title,
    required GenerationHistoryEntry entry,
  }) {
    final preview = entry.modelPreviewImageUrl?.trim() ?? '';
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FBFD),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFD5E4EC)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            title,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: Color(0xFF2A4E63),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            _formatDate(entry.createdAt),
            style: const TextStyle(fontSize: 10, color: Color(0xFF5C778A)),
          ),
          const SizedBox(height: 6),
          if (_looksLikeHttpUrl(preview))
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: Image.network(
                  preview,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => _previewFallback(),
                ),
              ),
            )
          else
            _previewFallback(),
        ],
      ),
    );
  }

  Widget _previewFallback() {
    return Container(
      height: 58,
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FB),
        borderRadius: BorderRadius.circular(6),
      ),
      child: const Center(
        child: Icon(Icons.view_in_ar, size: 20, color: Color(0xFF648296)),
      ),
    );
  }

  Widget _pathRow({
    required String label,
    required String value,
    required VoidCallback onCopy,
    VoidCallback? onOpenLocal,
    VoidCallback? onDownload,
  }) {
    return Row(
      children: <Widget>[
        SizedBox(
          width: 40,
          child: Text(
            '$label:',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: Color(0xFF274D62),
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, color: Color(0xFF4E6A7B)),
          ),
        ),
        IconButton(
          onPressed: onCopy,
          icon: const Icon(Icons.copy, size: 16),
          tooltip: 'Copy',
          visualDensity: VisualDensity.compact,
        ),
        if (onOpenLocal != null)
          IconButton(
            onPressed: onOpenLocal,
            icon: const Icon(Icons.folder_open, size: 16),
            tooltip: 'Open local',
            visualDensity: VisualDensity.compact,
          ),
        if (onDownload != null)
          IconButton(
            onPressed: onDownload,
            icon: const Icon(Icons.download, size: 16),
            tooltip: 'Download',
            visualDensity: VisualDensity.compact,
          ),
      ],
    );
  }

  Future<void> _copy(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
  }

  Future<void> _open(String ref) async {
    final uri = _toUri(ref);
    if (uri == null) {
      return;
    }
    await launchUrl(uri, mode: LaunchMode.externalApplication);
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

  bool _looksLikeHttpUrl(String value) {
    final trimmed = value.trim().toLowerCase();
    return trimmed.startsWith('http://') || trimmed.startsWith('https://');
  }

  String _formatDate(DateTime value) {
    final y = value.year.toString().padLeft(4, '0');
    final m = value.month.toString().padLeft(2, '0');
    final d = value.day.toString().padLeft(2, '0');
    final h = value.hour.toString().padLeft(2, '0');
    final min = value.minute.toString().padLeft(2, '0');
    return '$y-$m-$d $h:$min';
  }
}
