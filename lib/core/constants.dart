/// App-wide constants: API endpoints, Hive box names, pagination config.
class AppConstants {
  AppConstants._();

  // ---- API (Fake Store API: https://fakestoreapi.com) ----
  static const String baseUrl = 'https://fakestoreapi.com';
  static const String productsEndpoint = '$baseUrl/products';
  static const String categoriesEndpoint = '$baseUrl/products/categories';

  // ---- Hive ----
  static const String productBox = 'products_box';
  static const String metaBox = 'meta_box';
  static const String lastFetchKey = 'last_fetch_time';

  // ---- Pagination ----
  // Fake Store API has no server-side offset pagination, so we fetch the
  // full catalogue once (it's small) and paginate locally, per the
  // assignment's "simulate pagination locally" fallback.
  static const int pageSize = 8;

  // ---- Network ----
  static const Duration requestTimeout = Duration(seconds: 12);
}
