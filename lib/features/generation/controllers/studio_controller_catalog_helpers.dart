part of 'studio_controller.dart';

extension StudioControllerCatalogHelpers on StudioController {
  Future<void> _refreshCatalogCache() async {
    try {
      final list = await catalogStore.listProducts(limit: 200);
      _catalogProducts
        ..clear()
        ..addAll(list);
      _notify();
    } catch (_) {
      // Best-effort cache only.
    }
  }

  Future<bool> _handleCatalogCommand({
    required String prompt,
    required List<ChatAttachment> attachments,
  }) async {
    final normalized = prompt.trim();
    if (!normalized.toLowerCase().startsWith('/catalog')) {
      return false;
    }

    _append(role: ChatRole.user, content: normalized, attachments: attachments);

    final command = normalized.substring('/catalog'.length).trim();
    if (command.isEmpty || command == 'help') {
      _append(
        role: ChatRole.system,
        content:
            'Catalog usage:\n'
            '/catalog add <CODE> <TYPE> <NAME>\n'
            '/catalog list\n'
            '/catalog show <CODE>\n'
            'Attach one or more product images when using /catalog add.\n'
            'Tip: use the Products button in the top bar for GUI management.',
      );
      return true;
    }

    if (command.toLowerCase().startsWith('list')) {
      await _handleCatalogList();
      return true;
    }

    if (command.toLowerCase().startsWith('show ')) {
      final code = command.substring(5).trim();
      await _handleCatalogShow(code);
      return true;
    }

    if (command.toLowerCase().startsWith('add ')) {
      final args = command.substring(4).trim();
      await _handleCatalogAdd(args, attachments);
      return true;
    }

    _append(
      role: ChatRole.system,
      content: 'Unknown catalog command. Use /catalog help.',
    );
    return true;
  }

  Future<void> _handleCatalogList() async {
    final products = await catalogStore.listProducts(limit: 200);
    _catalogProducts
      ..clear()
      ..addAll(products);
    if (products.isEmpty) {
      _append(
        role: ChatRole.system,
        content: 'Catalog is empty. Add products using /catalog add ...',
      );
      return;
    }

    final lines = products
        .take(30)
        .map(
          (item) =>
              '${item.code} (${item.type}) - ${item.name} [assets: ${item.assets.length}]',
        )
        .join('\n');
    _append(
      role: ChatRole.system,
      content: 'Catalog products (${products.length}):\n$lines',
    );
  }

  Future<void> _handleCatalogShow(String rawCode) async {
    final code = rawCode.trim().toUpperCase();
    if (code.isEmpty) {
      _append(
        role: ChatRole.system,
        content: 'Missing code. Usage: /catalog show <CODE>',
      );
      return;
    }
    final product = await catalogStore.getByCode(code);
    if (product == null) {
      _append(
        role: ChatRole.system,
        content: 'Catalog product not found: $code',
      );
      return;
    }

    final tags = product.tags.isEmpty ? '-' : product.tags.join(', ');
    final sampleAssets = product.assets
        .take(5)
        .map((item) => '${item.kind}:${item.path}')
        .join('\n');
    _append(
      role: ChatRole.system,
      content:
          'Catalog product ${product.code}\n'
          'Type: ${product.type}\n'
          'Name: ${product.name}\n'
          'Description: ${product.description.isEmpty ? '-' : product.description}\n'
          'Tags: $tags\n'
          'Assets: ${product.assets.length}\n'
          '${sampleAssets.isEmpty ? '' : 'Sample assets:\n$sampleAssets'}',
    );
  }

  Future<void> _handleCatalogAdd(
    String args,
    List<ChatAttachment> attachments,
  ) async {
    final parsed = _parseCatalogAddArgs(args);
    if (parsed == null) {
      _append(
        role: ChatRole.system,
        content:
            'Invalid add command. Usage: /catalog add <CODE> <TYPE> <NAME>',
      );
      return;
    }

    if (attachments.isEmpty) {
      _append(
        role: ChatRole.system,
        content:
            'Attach one or more product images/files when using /catalog add.',
      );
      return;
    }

    await addCatalogProduct(
      input: CatalogProductInput(
        code: parsed.code,
        type: parsed.type,
        name: parsed.name,
        description: parsed.description,
        tags: <String>[parsed.type, ..._extractTagsFromName(parsed.name)],
      ),
      attachments: attachments,
      announceInChat: true,
    );
  }

  _CatalogAddArgs? _parseCatalogAddArgs(String raw) {
    final text = raw.trim();
    if (text.isEmpty) {
      return null;
    }

    final match = RegExp(
      r'^([A-Za-z0-9._-]+)\s+([A-Za-z0-9._-]+)\s+(.+)$',
    ).firstMatch(text);
    if (match == null) {
      return null;
    }

    final code = match.group(1)?.trim().toUpperCase() ?? '';
    final type = match.group(2)?.trim().toLowerCase() ?? '';
    final tail = match.group(3)?.trim() ?? '';
    if (code.isEmpty || type.isEmpty || tail.isEmpty) {
      return null;
    }

    // Optional JSON payload for richer metadata:
    // /catalog add WIN-2020 window {"name":"Sliding Window 2020","description":"..."}
    if (tail.startsWith('{') && tail.endsWith('}')) {
      try {
        final decoded = jsonDecode(tail);
        if (decoded is Map<String, dynamic>) {
          final name = (decoded['name'] ?? '').toString().trim();
          final description = (decoded['description'] ?? '').toString().trim();
          if (name.isNotEmpty) {
            return _CatalogAddArgs(
              code: code,
              type: type,
              name: name,
              description: description,
            );
          }
        }
      } catch (_) {
        // Fall back to plain-name mode below.
      }
    }

    return _CatalogAddArgs(code: code, type: type, name: tail, description: '');
  }

  List<String> _extractTagsFromName(String name) {
    return name
        .split(RegExp(r'[^a-zA-Z0-9]+'))
        .map((item) => item.trim().toLowerCase())
        .where((item) => item.length >= 3)
        .take(8)
        .toList(growable: false);
  }
}

class _CatalogAddArgs {
  const _CatalogAddArgs({
    required this.code,
    required this.type,
    required this.name,
    required this.description,
  });

  final String code;
  final String type;
  final String name;
  final String description;
}
