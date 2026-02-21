import 'package:aluminum/features/catalog/models/catalog_product.dart';
import 'package:aluminum/features/catalog/models/catalog_product_asset.dart';
import 'package:aluminum/features/chat/models/chat_attachment.dart';
import 'package:aluminum/features/generation/controllers/studio_controller.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mime/mime.dart';
import 'package:url_launcher/url_launcher.dart';

part 'catalog_manager_sheet_add_dialog.dart';
part 'catalog_manager_sheet_product_card.dart';

class CatalogManagerSheet extends StatefulWidget {
  const CatalogManagerSheet({required this.controller, super.key});

  final StudioController controller;

  @override
  State<CatalogManagerSheet> createState() => _CatalogManagerSheetState();
}

class _CatalogManagerSheetState extends State<CatalogManagerSheet> {
  bool _saving = false;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final products = _filterProducts(
          widget.controller.catalogProducts,
          _query,
        );
        final total = widget.controller.catalogProducts.length;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              children: <Widget>[
                Row(
                  children: <Widget>[
                    const Expanded(
                      child: Text(
                        'Product Catalog',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _saving
                          ? null
                          : () async {
                              await widget.controller.refreshCatalogProducts();
                            },
                      icon: const Icon(Icons.refresh, size: 16),
                      label: const Text('Refresh'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.icon(
                      onPressed: _saving ? null : _openAddProductDialog,
                      icon: const Icon(Icons.add, size: 16),
                      label: const Text('Add Product'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: TextField(
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.search, size: 18),
                          hintText: 'Search by code, name, type, tag...',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                        onChanged: (value) {
                          setState(() {
                            _query = value.trim().toLowerCase();
                          });
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: <Widget>[
                    Text(
                      'Showing ${products.length} of $total products',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF4F6A7B),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: products.isEmpty
                      ? Container(
                          width: double.infinity,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FBFD),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFD5E4EC)),
                          ),
                          child: const Padding(
                            padding: EdgeInsets.all(20),
                            child: Text(
                              'No products yet.\nClick Add Product and upload multiple reference images.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Color(0xFF5A7486)),
                            ),
                          ),
                        )
                      : Container(
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FBFD),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFD5E4EC)),
                          ),
                          child: ListView.separated(
                            padding: const EdgeInsets.all(10),
                            itemCount: products.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 8),
                            itemBuilder: (context, index) {
                              final item = products[index];
                              return _CatalogProductCard(
                                product: item,
                                isBusy: _saving,
                                onCopyCode: () async {
                                  await Clipboard.setData(
                                    ClipboardData(text: item.code),
                                  );
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('Copied ${item.code}'),
                                      ),
                                    );
                                  }
                                },
                                onDelete: () => _deleteProduct(item),
                              );
                            },
                          ),
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  List<CatalogProduct> _filterProducts(
    List<CatalogProduct> products,
    String query,
  ) {
    if (query.isEmpty) {
      return products;
    }
    return products
        .where((item) {
          final haystack = <String>[
            item.code,
            item.name,
            item.type,
            item.description,
            item.tags.join(' '),
          ].join(' ').toLowerCase();
          return haystack.contains(query);
        })
        .toList(growable: false);
  }

  Future<void> _openAddProductDialog() async {
    final result = await showDialog<_CatalogDraft>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _CatalogAddDialog(),
    );
    if (result == null) {
      return;
    }

    setState(() {
      _saving = true;
    });
    try {
      await widget.controller.addCatalogProduct(
        input: CatalogProductInput(
          code: result.code,
          name: result.name,
          type: result.type,
          description: result.description,
          tags: result.tags,
        ),
        attachments: result.attachments,
        announceInChat: true,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Saved ${result.code} with ${result.attachments.length} files.',
            ),
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save product: $error')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  Future<void> _deleteProduct(CatalogProduct product) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete product?'),
          content: Text(
            'Remove ${product.code} (${product.name}) and its ${product.assets.length} stored assets?',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (shouldDelete != true) {
      return;
    }

    setState(() {
      _saving = true;
    });
    try {
      await widget.controller.deleteCatalogProduct(product.code);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Deleted ${product.code}.')));
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not delete product: $error')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }
}
