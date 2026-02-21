import 'package:aluminum/features/catalog/services/catalog_store.dart';

CatalogStore createPlatformCatalogStore() {
  return const NoopCatalogStore();
}
