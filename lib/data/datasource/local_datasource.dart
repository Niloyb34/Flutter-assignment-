import 'dart:convert';
import 'package:hive_flutter/hive_flutter.dart';

import '../../core/constants.dart';
import '../model/product_model.dart';

/// Local persistence layer built on Hive.
///
/// Each product is stored as a JSON string keyed by its id (as a String).
/// Storing plain JSON instead of generated Hive TypeAdapters keeps the
/// project buildable without running `build_runner`, while still giving
/// us full offline read/write/CRUD support.
class LocalDataSource {
  Box<String>? _productBox;
  Box? _metaBox;

  Future<void> init() async {
    await Hive.initFlutter();
    _productBox = await Hive.openBox<String>(AppConstants.productBox);
    _metaBox = await Hive.openBox(AppConstants.metaBox);
  }

  Box<String> get _box {
    final box = _productBox;
    if (box == null) {
      throw StateError('LocalDataSource.init() must be called before use.');
    }
    return box;
  }

  /// Replaces the entire cached catalogue - used right after a
  /// successful full fetch from the API so offline mode always shows the
  /// most recently seen data.
  Future<void> cacheProducts(List<Product> products) async {
    final Map<String, String> entries = {
      for (final p in products) p.id.toString(): jsonEncode(p.toJson()),
    };
    await _box.clear();
    await _box.putAll(entries);
    await _metaBox?.put(
      AppConstants.lastFetchKey,
      DateTime.now().toIso8601String(),
    );
  }

  List<Product> getCachedProducts() {
    return _box.values
        .map((raw) => Product.fromJson(jsonDecode(raw) as Map<String, dynamic>))
        .toList()
      ..sort((a, b) => a.id.compareTo(b.id));
  }

  Product? getById(int id) {
    final raw = _box.get(id.toString());
    if (raw == null) return null;
    return Product.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> upsertProduct(Product product) async {
    await _box.put(product.id.toString(), jsonEncode(product.toJson()));
  }

  Future<void> deleteProduct(int id) async {
    await _box.delete(id.toString());
  }

  /// Generates a negative id for products created while offline / against
  /// a read-only API, so they never collide with real API ids.
  int nextLocalId() {
    final localIds = _box.values
        .map((raw) => Product.fromJson(jsonDecode(raw) as Map<String, dynamic>))
        .where((p) => p.isLocalOnly)
        .map((p) => p.id);
    if (localIds.isEmpty) return -1;
    return localIds.reduce((a, b) => a < b ? a : b) - 1;
  }

  DateTime? get lastFetchTime {
    final raw = _metaBox?.get(AppConstants.lastFetchKey) as String?;
    if (raw == null) return null;
    return DateTime.tryParse(raw);
  }

  bool get hasCachedData => _box.isNotEmpty;
}
