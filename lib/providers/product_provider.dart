import 'package:flutter/foundation.dart';

import '../core/constants.dart';
import '../data/datasource/remote_datasource.dart';
import '../data/model/product_model.dart';
import '../data/repository/product_repository.dart';
import '../services/connectivity_service.dart';

enum ViewStatus { initial, loading, loaded, error, empty }

/// Central state holder for the product list, search, pagination, and
/// CRUD operations. Screens read from this via [Provider]/[Consumer] and
/// never talk to the repository directly.
class ProductProvider extends ChangeNotifier {
  final ProductRepository repository;
  final ConnectivityService connectivity;

  ProductProvider({required this.repository, required this.connectivity}) {
    _listenToConnectivity();
  }

  ViewStatus status = ViewStatus.initial;
  String? errorMessage;
  bool isOffline = false;
  bool isRefreshing = false;

  List<Product> _allProducts = [];
  List<Product> _filtered = [];
  String _query = '';
  String _selectedCategory = 'All';

  int _visibleCount = AppConstants.pageSize;
  bool isLoadingMore = false;

  List<Product> get products =>
      _filtered.take(_visibleCount).toList(growable: false);

  bool get hasMore => _visibleCount < _filtered.length;

  List<String> get categories => [
        'All',
        ..._allProducts.map((p) => p.category).toSet().toList()..sort(),
      ];

  String get selectedCategory => _selectedCategory;
  String get query => _query;

  void _listenToConnectivity() {
    connectivity.onStatusChange.listen((online) {
      isOffline = !online;
      notifyListeners();
    });
  }

  Future<void> loadInitial() async {
    status = ViewStatus.loading;
    notifyListeners();
    await _fetch();
  }

  Future<void> refresh() async {
    isRefreshing = true;
    notifyListeners();
    await _fetch(isRefresh: true);
    isRefreshing = false;
    notifyListeners();
  }

  Future<void> _fetch({bool isRefresh = false}) async {
    try {
      final result = await repository.getProducts(forceRefresh: isRefresh);
      _allProducts = result;
      isOffline = false;
      _applyFilters();
      status = _filtered.isEmpty ? ViewStatus.empty : ViewStatus.loaded;
      errorMessage = null;
    } on OfflineFallbackException catch (e) {
      _allProducts = e.cachedProducts;
      isOffline = true;
      _applyFilters();
      status = _filtered.isEmpty ? ViewStatus.empty : ViewStatus.loaded;
      errorMessage = null;
    } on ApiException catch (e) {
      status = ViewStatus.error;
      errorMessage = e.message;
    } catch (e) {
      status = ViewStatus.error;
      errorMessage = 'Something went wrong. Please try again.';
    }
    notifyListeners();
  }

  void search(String value) {
    _query = value;
    _applyFilters();
    notifyListeners();
  }

  void filterByCategory(String category) {
    _selectedCategory = category;
    _applyFilters();
    notifyListeners();
  }

  void _applyFilters() {
    _filtered = _allProducts.where((p) {
      final matchesQuery = _query.isEmpty ||
          p.title.toLowerCase().contains(_query.toLowerCase()) ||
          p.category.toLowerCase().contains(_query.toLowerCase());
      final matchesCategory =
          _selectedCategory == 'All' || p.category == _selectedCategory;
      return matchesQuery && matchesCategory;
    }).toList();
    _visibleCount = AppConstants.pageSize;
  }

  /// Simulated pagination: Fake Store API returns the whole catalogue in
  /// one call, so "loading more" just reveals more of the already-fetched
  /// (and filtered) list, with a short delay so the UI reads naturally as
  /// an infinite-scroll fetch.
  Future<void> loadMore() async {
    if (!hasMore || isLoadingMore) return;
    isLoadingMore = true;
    notifyListeners();
    await Future.delayed(const Duration(milliseconds: 400));
    _visibleCount =
        (_visibleCount + AppConstants.pageSize).clamp(0, _filtered.length);
    isLoadingMore = false;
    notifyListeners();
  }

  Product? findById(int id) {
    try {
      return _allProducts.firstWhere((p) => p.id == id);
    } catch (_) {
      return null;
    }
  }

  Future<void> addProduct(Product product) async {
    final created = await repository.createProduct(product);
    _allProducts.insert(0, created);
    _applyFilters();
    notifyListeners();
  }

  Future<void> updateProduct(Product product) async {
    final updated = await repository.updateProduct(product);
    final index = _allProducts.indexWhere((p) => p.id == updated.id);
    if (index != -1) _allProducts[index] = updated;
    _applyFilters();
    notifyListeners();
  }

  Future<void> deleteProduct(Product product) async {
    await repository.deleteProduct(product);
    _allProducts.removeWhere((p) => p.id == product.id);
    _applyFilters();
    notifyListeners();
  }

  Future<void> toggleFavorite(Product product) async {
    final updated = await repository.toggleFavorite(product);
    final index = _allProducts.indexWhere((p) => p.id == updated.id);
    if (index != -1) _allProducts[index] = updated;
    _applyFilters();
    notifyListeners();
  }
}
