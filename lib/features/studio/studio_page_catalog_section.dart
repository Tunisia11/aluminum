part of 'studio_page.dart';

extension _StudioPageCatalogSection on _StudioPageState {
  Widget _buildCatalogQuickPane() {
    final products = _controller.catalogProducts;
    if (products.isEmpty) {
      return LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxHeight < 120;
          return Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: const Color(0xFFF8FBFD),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFD5E4EC)),
            ),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: compact
                    ? const Text(
                        'No catalog products yet.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF577287),
                          fontWeight: FontWeight.w600,
                        ),
                      )
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          const Text(
                            'No products added yet.',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF325468),
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Add your aluminum doors/windows catalog to improve generation accuracy.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF577287),
                            ),
                          ),
                          const SizedBox(height: 10),
                          FilledButton.tonalIcon(
                            onPressed: _openCatalogManager,
                            icon: const Icon(Icons.add, size: 16),
                            label: const Text('Add Product'),
                          ),
                        ],
                      ),
              ),
            ),
          );
        },
      );
    }

    final preview = products.take(6).toList(growable: false);
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxHeight < 130;
        return Container(
          decoration: BoxDecoration(
            color: const Color(0xFFF8FBFD),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFD5E4EC)),
          ),
          child: Column(
            children: <Widget>[
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.all(8),
                  itemCount: preview.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 6),
                  itemBuilder: (context, index) {
                    final product = preview[index];
                    final info =
                        '${product.type} • images ${product.imageAssets.length} • assets ${product.assets.length}';
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFD8E6EE)),
                      ),
                      child: Row(
                        children: <Widget>[
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  '${product.code} • ${product.name}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF1E3F52),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  info,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Color(0xFF557183),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Copy code',
                            onPressed: () async {
                              await Clipboard.setData(
                                ClipboardData(text: product.code),
                              );
                              if (!context.mounted) {
                                return;
                              }
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Copied ${product.code}'),
                                ),
                              );
                            },
                            icon: const Icon(Icons.code, size: 17),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              if (!compact)
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                  child: Row(
                    children: <Widget>[
                      Text(
                        '${products.length} total products',
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFF5C788A),
                        ),
                      ),
                      const Spacer(),
                      TextButton.icon(
                        onPressed: _openCatalogManager,
                        icon: const Icon(Icons.tune, size: 16),
                        label: const Text('Manage'),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _openCatalogManager() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) {
        return SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.82,
          child: CatalogManagerSheet(controller: _controller),
        );
      },
    );
  }
}
