import 'package:aluminum/features/catalog/models/catalog_product.dart';
import 'package:aluminum/features/catalog/models/catalog_product_asset.dart';
import 'package:aluminum/features/catalog/services/catalog_store_stub.dart'
    if (dart.library.io) 'package:aluminum/features/catalog/services/catalog_store_io.dart';

abstract class CatalogStore {
  Future<void> upsertProduct(CatalogProductInput input);

  Future<void> addAssets(String productCode, List<CatalogAssetSeed> assets);

  Future<void> deleteProduct(String code);

  Future<List<CatalogProduct>> listProducts({int limit = 200});

  Future<CatalogProduct?> getByCode(String code);

  Future<List<CatalogProduct>> resolveProductsInPrompt(String prompt);
}

class NoopCatalogStore implements CatalogStore {
  const NoopCatalogStore();

  @override
  Future<void> addAssets(
    String productCode,
    List<CatalogAssetSeed> assets,
  ) async {
    return;
  }

  @override
  Future<CatalogProduct?> getByCode(String code) async {
    return null;
  }

  @override
  Future<void> deleteProduct(String code) async {
    return;
  }

  @override
  Future<List<CatalogProduct>> listProducts({int limit = 200}) async {
    return const <CatalogProduct>[];
  }

  @override
  Future<List<CatalogProduct>> resolveProductsInPrompt(String prompt) async {
    return const <CatalogProduct>[];
  }

  @override
  Future<void> upsertProduct(CatalogProductInput input) async {
    return;
  }
}

CatalogStore createCatalogStore() {
  return createPlatformCatalogStore();
}
