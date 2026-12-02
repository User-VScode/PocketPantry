import 'dart:convert';

import 'package:http/http.dart' as http;

abstract interface class BarcodeLookupService {
  Future<String> lookupProductName(String barcode);
}

class ProductNotFoundException implements Exception {
  const ProductNotFoundException();

  @override
  String toString() => 'Product not found';
}

class BarcodeLookupNetworkException implements Exception {
  const BarcodeLookupNetworkException();

  @override
  String toString() => 'No connection, try again';
}

class OpenFoodFactsService implements BarcodeLookupService {
  OpenFoodFactsService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  @override
  Future<String> lookupProductName(String barcode) async {
    final normalizedBarcode = barcode.trim();
    if (normalizedBarcode.isEmpty) throw const ProductNotFoundException();

    final uri = Uri.https(
      'world.openfoodfacts.org',
      '/api/v2/product/$normalizedBarcode.json',
      <String, String>{'fields': 'product_name'},
    );

    try {
      final response = await _client.get(uri).timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) {
        throw const BarcodeLookupNetworkException();
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic> || decoded['status'] == 0) {
        throw const ProductNotFoundException();
      }

      final product = decoded['product'];
      final name = product is Map<String, dynamic>
          ? product['product_name']?.toString().trim()
          : null;
      if (name == null || name.isEmpty) {
        throw const ProductNotFoundException();
      }
      return name;
    } on ProductNotFoundException {
      rethrow;
    } on BarcodeLookupNetworkException {
      rethrow;
    } catch (_) {
      throw const BarcodeLookupNetworkException();
    }
  }

  void close() => _client.close();
}
