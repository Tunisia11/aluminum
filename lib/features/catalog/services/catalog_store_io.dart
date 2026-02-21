import 'dart:convert';
import 'dart:io';

import 'package:aluminum/features/catalog/models/catalog_product.dart';
import 'package:aluminum/features/catalog/models/catalog_product_asset.dart';
import 'package:aluminum/features/catalog/services/catalog_store.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';

CatalogStore createPlatformCatalogStore() {
  return IoCatalogStore();
}

class IoCatalogStore implements CatalogStore {
  static const _dbFileName = 'catalog.db';

  Database? _db;

  @override
  Future<void> upsertProduct(CatalogProductInput input) async {
    final db = await _database();
    final now = DateTime.now().toUtc().toIso8601String();
    final code = _normalizeCode(input.code);
    final tagsJson = jsonEncode(
      input.tags
          .map((item) => item.trim())
          .where((item) => item.isNotEmpty)
          .toList(growable: false),
    );

    db.execute(
      '''
      INSERT INTO products (
        code, name, type, description, tags_json, default_model_path,
        default_model_url, created_at, updated_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
      ON CONFLICT(code) DO UPDATE SET
        name=excluded.name,
        type=excluded.type,
        description=excluded.description,
        tags_json=excluded.tags_json,
        default_model_path=excluded.default_model_path,
        default_model_url=excluded.default_model_url,
        updated_at=excluded.updated_at;
      ''',
      <Object?>[
        code,
        input.name.trim(),
        input.type.trim().toLowerCase(),
        input.description.trim(),
        tagsJson,
        input.defaultModelPath?.trim(),
        input.defaultModelUrl?.trim(),
        now,
        now,
      ],
    );
  }

  @override
  Future<void> addAssets(
    String productCode,
    List<CatalogAssetSeed> assets,
  ) async {
    if (assets.isEmpty) {
      return;
    }
    final db = await _database();
    final code = _normalizeCode(productCode);
    final now = DateTime.now().toUtc().toIso8601String();
    final assetDir = await _assetsDirectory(code);

    for (final asset in assets) {
      if (asset.bytes.isEmpty) {
        continue;
      }
      final kind = _normalizeKind(asset.kind);
      final filePath = await _writeAssetFile(assetDir, code, asset);
      db.execute(
        '''
        INSERT OR IGNORE INTO product_assets (
          product_code, kind, path, source_url, created_at
        ) VALUES (?, ?, ?, ?, ?)
        ''',
        <Object?>[code, kind, filePath, null, now],
      );
    }
  }

  @override
  Future<void> deleteProduct(String code) async {
    final db = await _database();
    final normalized = _normalizeCode(code);

    final rows = db.select(
      'SELECT path FROM product_assets WHERE product_code = ?',
      <Object?>[normalized],
    );

    for (final row in rows) {
      final path = (row['path'] as String?)?.trim() ?? '';
      if (path.isEmpty) {
        continue;
      }
      final file = File(path);
      if (await file.exists()) {
        try {
          await file.delete();
        } catch (_) {
          // Best-effort cleanup.
        }
      }
    }

    db.execute('DELETE FROM product_assets WHERE product_code = ?', <Object?>[
      normalized,
    ]);
    db.execute('DELETE FROM products WHERE code = ?', <Object?>[normalized]);

    final support = await getApplicationSupportDirectory();
    final dir = Directory('${support.path}/catalog_assets/$normalized');
    if (await dir.exists()) {
      try {
        await dir.delete(recursive: true);
      } catch (_) {
        // Best-effort cleanup.
      }
    }
  }

  @override
  Future<List<CatalogProduct>> listProducts({int limit = 200}) async {
    final db = await _database();
    final safeLimit = limit <= 0 ? 200 : limit;
    final rows = db.select(
      '''
      SELECT code, name, type, description, tags_json, default_model_path,
             default_model_url, created_at, updated_at
      FROM products
      ORDER BY updated_at DESC
      LIMIT ?
      ''',
      <Object?>[safeLimit],
    );

    final products = <CatalogProduct>[];
    for (final row in rows) {
      products.add(_productFromRow(row));
    }

    return _attachAssets(products);
  }

  @override
  Future<CatalogProduct?> getByCode(String code) async {
    final db = await _database();
    final normalized = _normalizeCode(code);
    final rows = db.select(
      '''
      SELECT code, name, type, description, tags_json, default_model_path,
             default_model_url, created_at, updated_at
      FROM products
      WHERE code = ?
      LIMIT 1
      ''',
      <Object?>[normalized],
    );
    if (rows.isEmpty) {
      return null;
    }

    final product = _productFromRow(rows.first);
    return _attachAssets(<CatalogProduct>[
      product,
    ]).then((value) => value.first);
  }

  @override
  Future<List<CatalogProduct>> resolveProductsInPrompt(String prompt) async {
    final text = prompt.trim().toLowerCase();
    if (text.isEmpty) {
      return const <CatalogProduct>[];
    }

    final listed = await listProducts(limit: 500);
    if (listed.isEmpty) {
      return const <CatalogProduct>[];
    }

    final normalizedPrompt = _normalizeForMatch(text);
    final matched = <CatalogProduct>[];
    for (final product in listed) {
      final code = product.code.toLowerCase();
      final name = product.name.toLowerCase();
      final normalizedCode = _normalizeForMatch(code);
      final normalizedName = _normalizeForMatch(name);
      final tagMatch = product.tags.any((tag) {
        final raw = tag.trim().toLowerCase();
        if (raw.isEmpty) {
          return false;
        }
        final normalizedTag = _normalizeForMatch(raw);
        return text.contains(raw) ||
            (normalizedTag.length >= 3 &&
                normalizedPrompt.contains(normalizedTag));
      });
      final codeMatch =
          text.contains('#$code') ||
          text.contains(code) ||
          text.contains('type $code') ||
          (normalizedCode.length >= 3 &&
              normalizedPrompt.contains(normalizedCode));
      final nameMatch =
          (name.length >= 4 && text.contains(name)) ||
          (normalizedName.length >= 4 &&
              normalizedPrompt.contains(normalizedName));
      if (codeMatch || nameMatch || tagMatch) {
        matched.add(product);
      }
    }
    return matched;
  }

  String _normalizeForMatch(String value) {
    return value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '');
  }

  Future<Database> _database() async {
    final existing = _db;
    if (existing != null) {
      return existing;
    }

    final dbFile = await _dbFile();
    final database = sqlite3.open(dbFile.path);
    _initialize(database);
    _db = database;
    return database;
  }

  void _initialize(Database db) {
    db.execute('PRAGMA journal_mode=WAL;');
    db.execute('''
      CREATE TABLE IF NOT EXISTS products (
        code TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        description TEXT NOT NULL DEFAULT '',
        tags_json TEXT NOT NULL DEFAULT '[]',
        default_model_path TEXT,
        default_model_url TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      );
      ''');

    db.execute('''
      CREATE TABLE IF NOT EXISTS product_assets (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        product_code TEXT NOT NULL,
        kind TEXT NOT NULL,
        path TEXT NOT NULL,
        source_url TEXT,
        created_at TEXT NOT NULL,
        UNIQUE(product_code, kind, path),
        FOREIGN KEY(product_code) REFERENCES products(code) ON DELETE CASCADE
      );
      ''');

    db.execute(
      'CREATE INDEX IF NOT EXISTS idx_product_assets_code ON product_assets(product_code);',
    );
    db.execute(
      'CREATE INDEX IF NOT EXISTS idx_products_updated_at ON products(updated_at DESC);',
    );
  }

  Future<File> _dbFile() async {
    final support = await getApplicationSupportDirectory();
    final file = File('${support.path}/$_dbFileName');
    if (!await file.parent.exists()) {
      await file.parent.create(recursive: true);
    }
    return file;
  }

  Future<Directory> _assetsDirectory(String code) async {
    final support = await getApplicationSupportDirectory();
    final dir = Directory('${support.path}/catalog_assets/$code');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<String> _writeAssetFile(
    Directory dir,
    String code,
    CatalogAssetSeed asset,
  ) async {
    final safeName = _sanitizeName(asset.fileName);
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final file = File('${dir.path}/${code}_${stamp}_$safeName');
    await file.writeAsBytes(asset.bytes, flush: true);
    return file.path;
  }

  Future<List<CatalogProduct>> _attachAssets(
    List<CatalogProduct> products,
  ) async {
    if (products.isEmpty) {
      return products;
    }
    final db = await _database();
    final result = <CatalogProduct>[];

    for (final product in products) {
      final rows = db.select(
        '''
        SELECT id, product_code, kind, path, source_url, created_at
        FROM product_assets
        WHERE product_code = ?
        ORDER BY id ASC
        ''',
        <Object?>[product.code],
      );
      final assets = rows.map(_assetFromRow).toList(growable: false);
      result.add(
        CatalogProduct(
          code: product.code,
          name: product.name,
          type: product.type,
          description: product.description,
          tags: product.tags,
          createdAt: product.createdAt,
          updatedAt: product.updatedAt,
          defaultModelPath: product.defaultModelPath,
          defaultModelUrl: product.defaultModelUrl,
          assets: assets,
        ),
      );
    }
    return result;
  }

  CatalogProduct _productFromRow(Row row) {
    final rawTags = (row['tags_json'] ?? '[]').toString();
    final tags = _decodeTags(rawTags);
    return CatalogProduct(
      code: (row['code'] ?? '').toString(),
      name: (row['name'] ?? '').toString(),
      type: (row['type'] ?? '').toString(),
      description: (row['description'] ?? '').toString(),
      tags: tags,
      createdAt:
          DateTime.tryParse((row['created_at'] ?? '').toString()) ??
          DateTime.now(),
      updatedAt:
          DateTime.tryParse((row['updated_at'] ?? '').toString()) ??
          DateTime.now(),
      defaultModelPath: (row['default_model_path'] as String?)?.trim(),
      defaultModelUrl: (row['default_model_url'] as String?)?.trim(),
    );
  }

  CatalogProductAsset _assetFromRow(Row row) {
    return CatalogProductAsset(
      id: row['id'] as int,
      productCode: (row['product_code'] ?? '').toString(),
      kind: (row['kind'] ?? '').toString(),
      path: (row['path'] ?? '').toString(),
      sourceUrl: (row['source_url'] as String?)?.trim(),
      createdAt:
          DateTime.tryParse((row['created_at'] ?? '').toString()) ??
          DateTime.now(),
    );
  }

  List<String> _decodeTags(String value) {
    try {
      final decoded = jsonDecode(value);
      if (decoded is! List<dynamic>) {
        return const <String>[];
      }
      return decoded
          .map((item) => '$item'.trim())
          .where((item) => item.isNotEmpty)
          .toList(growable: false);
    } catch (_) {
      return const <String>[];
    }
  }

  String _normalizeCode(String value) {
    return value.trim().toUpperCase();
  }

  String _normalizeKind(String value) {
    final normalized = value.trim().toLowerCase();
    if (normalized.isEmpty) {
      return 'file';
    }
    return normalized;
  }

  String _sanitizeName(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      return 'asset.bin';
    }
    return trimmed.replaceAll(RegExp(r'[^a-zA-Z0-9._-]+'), '_');
  }
}
