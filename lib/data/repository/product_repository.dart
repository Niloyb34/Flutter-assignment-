import '../datasource/local_datasource.dart';
import '../datasource/remote_datasource.dart';
import '../model/product_model.dart';

/// Single source of truth the UI talks to. Decides whether to hit the
/// network or fall back to the Hive cache, and keeps both in sync after
/// every write.
class ProductRepository {
  final RemoteDataSource remote;
  final LocalDataSource local;

  ProductRepository({required this.remote, required this.local});

  /// Fetches from the network and refreshes the cache. If the network
  /// call fails, falls back to whatever is cached so the app still shows
  /// data (per the offline-cache requirement) and surfaces the error so
  /// the UI can inform the user it's showing stale data.
  Future<List<Product>> getProducts({bool forceRefresh = false}) async {
    try {
      final products = await remote.fetchAllProducts();
      // Preserve locally-created (negative id) products and favorite flags
      // that only exist in the cache, since the fake API doesn't persist them.
      final cachedLocalOnly =
          local.getCachedProducts().where((p) => p.isLocalOnly);
      final favoriteIds = local
          .getCachedProducts()
          .where((p) => p.isFavorite)
          .map((p) => p.id)
          .toSet();

      final merged = [
        ...products.map(
          (p) => favoriteIds.contains(p.id) ? p.copyWith(isFavorite: true) : p,
        ),
        ...cachedLocalOnly,
      ];

      await local.cacheProducts(merged);
      return merged;
    } catch (e) {
      final cached = local.getCachedProducts();
      if (cached.isNotEmpty) {
        // Bubble up a specific marker the UI can use to show a "showing
        // offline data" banner instead of a hard error screen.
        throw OfflineFallbackException(cached);
      }
      rethrow;
    }
  }

  List<Product> getCachedProducts() => local.getCachedProducts();

  bool get hasCache => local.hasCachedData;

  DateTime? get lastSyncedAt => local.lastFetchTime;

  Future<Product> createProduct(Product product) async {
    try {
      final created = await remote.createProduct(product);
      // Fake Store API always returns id 21 regardless of how many items
      // exist, so we keep OUR real content but store it under a safe
      // local id to avoid overwriting an existing product with id 21.
      final safeProduct = created.copyWith(
        id: local.nextLocalId(),
        title: product.title,
        price: product.price,
        description: product.description,
        category: product.category,
        image: product.image,
        isLocalOnly: true,
      );
      await local.upsertProduct(safeProduct);
      return safeProduct;
    } catch (_) {
      // Read-only / offline fallback: store purely locally.
      final localProduct = product.copyWith(
        id: local.nextLocalId(),
        isLocalOnly: true,
      );
      await local.upsertProduct(localProduct);
      return localProduct;
    }
  }

  Future<Product> updateProduct(Product product) async {
    if (product.isLocalOnly || product.id < 0) {
      await local.upsertProduct(product);
      return product;
    }
    try {
      await remote.updateProduct(product);
    } catch (_) {
      // API unreachable: still apply the edit locally so the user's
      // change isn't lost, matching the offline-first requirement.
    }
    await local.upsertProduct(product);
    return product;
  }

  Future<void> deleteProduct(Product product) async {
    if (!product.isLocalOnly && product.id >= 0) {
      try {
        await remote.deleteProduct(product.id);
      } catch (_) {
        // Ignore network failure - still remove from local cache below so
        // the UI reflects the user's intent immediately.
      }
    }
    await local.deleteProduct(product.id);
  }

  Future<Product> toggleFavorite(Product product) async {
    final updated = product.copyWith(isFavorite: !product.isFavorite);
    await local.upsertProduct(updated);
    return updated;
  }
}

/// Signals that live data could not be fetched, but cached data is being
/// returned instead. Carries the cached list so callers don't need a
/// second lookup.
class OfflineFallbackException implements Exception {
  final List<Product> cachedProducts;
  OfflineFallbackException(this.cachedProducts);
}
