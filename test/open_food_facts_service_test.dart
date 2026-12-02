import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pocketpantry/services/open_food_facts_service.dart';

void main() {
  test('uses the required Open Food Facts endpoint and returns product name', () async {
    final client = MockClient((request) async {
      expect(request.url.host, 'world.openfoodfacts.org');
      expect(request.url.path, '/api/v2/product/3017624010701.json');
      expect(request.url.queryParameters['fields'], 'product_name');
      return http.Response(
        jsonEncode(<String, Object?>{
          'status': 1,
          'product': <String, Object?>{'product_name': 'Nutella'},
        }),
        200,
      );
    });
    final service = OpenFoodFactsService(client: client);

    expect(await service.lookupProductName('3017624010701'), 'Nutella');
    service.close();
  });

  test('reports Product not found for status zero', () async {
    final service = OpenFoodFactsService(
      client: MockClient((_) async => http.Response(
            jsonEncode(<String, Object?>{'status': 0}),
            200,
          )),
    );

    expect(
      () => service.lookupProductName('0000000000000'),
      throwsA(isA<ProductNotFoundException>()),
    );
    service.close();
  });

  test('reports Product not found when the product name is missing', () async {
    final service = OpenFoodFactsService(
      client: MockClient((_) async => http.Response(
            jsonEncode(<String, Object?>{
              'status': 1,
              'product': <String, Object?>{},
            }),
            200,
          )),
    );

    expect(
      () => service.lookupProductName('1234567890123'),
      throwsA(isA<ProductNotFoundException>()),
    );
    service.close();
  });

  test('reports a connection error for a failed HTTP request', () async {
    final service = OpenFoodFactsService(
      client: MockClient((_) async => http.Response('server unavailable', 503)),
    );

    expect(
      () => service.lookupProductName('3017624010701'),
      throwsA(isA<BarcodeLookupNetworkException>()),
    );
    service.close();
  });
}
