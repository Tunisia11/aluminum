part of 'catalog_manager_sheet.dart';

class _CatalogProductCard extends StatelessWidget {
  const _CatalogProductCard({
    required this.product,
    required this.isBusy,
    required this.onCopyCode,
    required this.onDelete,
  });

  final CatalogProduct product;
  final bool isBusy;
  final VoidCallback onCopyCode;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final tags = product.tags.take(8).join(', ');
    final assets = product.assets;
    final sampleAssets = assets.take(6).toList(growable: false);
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFD8E6EE)),
      ),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        childrenPadding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
        title: Text(
          '${product.code}  ${product.name}',
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            color: Color(0xFF1E3F52),
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            '${product.type} • assets ${product.assets.length} • images ${product.imageAssets.length}',
            style: const TextStyle(fontSize: 11, color: Color(0xFF537082)),
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            IconButton(
              tooltip: 'Copy code',
              onPressed: onCopyCode,
              icon: const Icon(Icons.copy, size: 16),
            ),
            IconButton(
              tooltip: 'Delete product',
              onPressed: isBusy ? null : onDelete,
              icon: const Icon(Icons.delete_outline, size: 18),
            ),
          ],
        ),
        children: <Widget>[
          if (product.description.trim().isNotEmpty)
            Text(
              product.description,
              style: const TextStyle(fontSize: 12, color: Color(0xFF4B687A)),
            ),
          if (tags.isNotEmpty) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              'Tags: $tags',
              style: const TextStyle(fontSize: 11, color: Color(0xFF537082)),
            ),
          ],
          if (sampleAssets.isNotEmpty) ...<Widget>[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: sampleAssets
                    .map((asset) => _CatalogAssetChip(asset: asset))
                    .toList(growable: false),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CatalogAssetChip extends StatelessWidget {
  const _CatalogAssetChip({required this.asset});

  final CatalogProductAsset asset;

  @override
  Widget build(BuildContext context) {
    final name = _fileName(asset.path);
    final icon = asset.isImage ? Icons.image_outlined : Icons.insert_drive_file;
    return ActionChip(
      avatar: Icon(icon, size: 15),
      label: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 240),
        child: Text(name, overflow: TextOverflow.ellipsis),
      ),
      onPressed: () => _openAsset(context, asset.path),
    );
  }

  String _fileName(String path) {
    final normalized = path.replaceAll('\\', '/');
    final index = normalized.lastIndexOf('/');
    if (index < 0 || index == normalized.length - 1) {
      return path;
    }
    return normalized.substring(index + 1);
  }

  Future<void> _openAsset(BuildContext context, String path) async {
    final uri = Uri.file(path);
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open asset file.')),
      );
    }
  }
}
