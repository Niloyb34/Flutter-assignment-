import 'dart:convert';
import 'package:http/http.dart' as http;

import '../../core/constants.dart';
import '../model/product_model.dart';

/// Thrown for any failure talking to the remote API (timeout, non-2xx
/// status, malformed body, etc). The UI layer catches this and shows a
/// friendly error state instead of crashing.
class ApiException implements Exception {
  final String message;
  ApiException(this.message);

  @override
  String toString() => message;
}

/// All raw network calls live here. Nothing else in the app talks to
/// `http` directly - the repository decides how to combine this with the
/// local cache.
class RemoteDataSource {
  final http.Client _client;

  RemoteDataSource({http.Client? client}) : _client = client ?? http.Client();

  Future<List<Product>> fetchAllProducts() async {
    try {
      final response = await _client
          .get(Uri.parse(AppConstants.productsEndpoint))
          .timeout(AppConstants.requestTimeout);

      if (response.statusCode == 200) {
        final List<dynamic> body = jsonDecode(response.body) as List<dynamic>;
        return body
            .map((e) => Product.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      throw ApiException('Server returned status ${response.statusCode}');
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('Could not reach the server. Check your connection.');
    }
  }

  Future<Product> fetchProductById(int id) async {
    try {
      final response = await _client
          .get(Uri.parse('${AppConstants.productsEndpoint}/$id'))
          .timeout(AppConstants.requestTimeout);

      if (response.statusCode == 200) {
        return Product.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }
      throw ApiException('Server returned status ${response.statusCode}');
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('Could not reach the server. Check your connection.');
    }
  }

  /// Fake Store API echoes back a fake new id (usually 21) for every
  /// POST - it does not actually persist the product server-side. We
  /// still call it to satisfy the "use the real API" requirement, and
  /// rely on the local cache to make the change feel permanent.
  Future<Product> createProduct(Product product) async {
    try {
      final response = await _client
          .post(
            Uri.parse(AppConstants.productsEndpoint),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(product.toApiPayload()),
          )
          .timeout(AppConstants.requestTimeout);

      if (response.statusCode == 200 || response.statusCode == 201) {
        return Product.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }
      throw ApiException('Failed to create product (${response.statusCode}).');
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('Could not reach the server. Check your connection.');
    }
  }

  Future<Product> updateProduct(Product product) async {
    try {
      final response = await _client
          .put(
            Uri.parse('${AppConstants.productsEndpoint}/${product.id}'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(product.toApiPayload()),
          )
          .timeout(AppConstants.requestTimeout);

      if (response.statusCode == 200) {
        return Product.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }
      throw ApiException('Failed to update product (${response.statusCode}).');
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('Could not reach the server. Check your connection.');
    }
  }

  Future<void> deleteProduct(int id) async {
    try {
      final response = await _client
          .delete(Uri.parse('${AppConstants.productsEndpoint}/$id'))
          .timeout(AppConstants.requestTimeout);

      if (response.statusCode != 200) {
        throw ApiException('Failed to delete product (${response.statusCode}).');
      }
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('Could not reach the server. Check your connection.');
    }
  }
}
