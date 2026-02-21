class CatalogProductAsset {
  const CatalogProductAsset({
    required this.id,
    required this.productCode,
    required this.kind,
    required this.path,
    this.sourceUrl,
    required this.createdAt,
  });

  final int id;
  final String productCode;
  final String kind;
  final String path;
  final String? sourceUrl;
  final DateTime createdAt;

  bool get isImage => kind == 'image';
  bool get isModel => kind == 'model';
}

class CatalogAssetSeed {
  const CatalogAssetSeed({
    required this.fileName,
    required this.bytes,
    required this.kind,
    this.mimeType,
  });

  final String fileName;
  final List<int> bytes;
  final String kind;
  final String? mimeType;
}
