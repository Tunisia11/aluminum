import 'package:aluminum/features/catalog/models/catalog_product_asset.dart';

class CatalogProduct {
  const CatalogProduct({
    required this.code,
    required this.name,
    required this.type,
    required this.description,
    required this.tags,
    required this.createdAt,
    required this.updatedAt,
    this.defaultModelPath,
    this.defaultModelUrl,
    this.assets = const <CatalogProductAsset>[],
  });

  final String code;
  final String name;
  final String type;
  final String description;
  final List<String> tags;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? defaultModelPath;
  final String? defaultModelUrl;
  final List<CatalogProductAsset> assets;

  List<CatalogProductAsset> get imageAssets {
    return assets.where((item) => item.isImage).toList(growable: false);
  }
}

class CatalogProductInput {
  const CatalogProductInput({
    required this.code,
    required this.name,
    required this.type,
    this.description = '',
    this.tags = const <String>[],
    this.defaultModelPath,
    this.defaultModelUrl,
  });

  final String code;
  final String name;
  final String type;
  final String description;
  final List<String> tags;
  final String? defaultModelPath;
  final String? defaultModelUrl;
}
