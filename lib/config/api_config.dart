import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Configuración y utilidades centralizadas para la API de PrestaShop.
class ApiConfig {
  static const String baseUrl = 'https://farmaciaguerrerozieza.com';
  static const String apiBaseUrl = '$baseUrl/api';

  // Permite inyectar claves por --dart-define en compilación de producción
  static const String apiKey = String.fromEnvironment(
    'PRESTASHOP_API_KEY',
    defaultValue: 'CGVBYEAKW3KG46ZY4JQWT8Q8433F6YBS',
  );

  static const String appSecretKey = String.fromEnvironment(
    'APP_CART_SECRET',
    defaultValue: 'FarmaciaGuerrero_App_25_SecretKey_X7k9m2',
  );

  static const String contactEmail = 'farmaciaguerrerocb@gmail.com';
  static const String cartSyncUrl = '$baseUrl/api_cart_sync.php';

  static String appCartWebUrl(dynamic idCart, dynamic secureKey) =>
      '$baseUrl/carrito-app.php?id_cart=$idCart&key=$secureKey';

  static const Duration defaultTimeout = Duration(seconds: 15);

  // Cache en memoria para categorías raíz
  static List<Map<String, dynamic>>? _cachedRootCategories;
  static DateTime? _categoriesCachedAt;
  static const Duration _categoriesCacheTtl = Duration(minutes: 10);

  // ═══════════════════════════════════════════════════════════
  // UTILIDADES DE PARSEO Y PRECIOS
  // ═══════════════════════════════════════════════════════════

  static String extractName(dynamic rawName, {String fallback = 'Sin nombre'}) {
    if (rawName == null) return fallback;
    if (rawName is String) {
      return rawName.trim().isEmpty ? fallback : rawName;
    }
    if (rawName is Map) {
      final lang = rawName['language'];
      if (lang is List && lang.isNotEmpty) {
        final first = lang.first;
        if (first is Map) {
          return first['value']?.toString() ?? fallback;
        }
        return first?.toString() ?? fallback;
      }
      if (lang is Map) {
        return lang['value']?.toString() ?? fallback;
      }
      if (rawName['value'] != null) {
        return rawName['value'].toString();
      }
    }
    if (rawName is List && rawName.isNotEmpty) {
      return extractName(rawName.first, fallback: fallback);
    }
    return rawName.toString();
  }

  static double parseDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is num) return value.toDouble();
    if (value is String) {
      return double.tryParse(value.replaceAll(',', '.')) ?? 0.0;
    }
    return 0.0;
  }

  static int parseInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString()) ?? 0;
  }

  /// Porcentaje de IVA según `id_tax_rules_group` en PrestaShop
  static double taxRateForGroup(dynamic taxGroupId) {
    switch (taxGroupId?.toString()) {
      case '1':
        return 4.0;
      case '2':
        return 10.0;
      case '3':
        return 21.0;
      default:
        return 0.0;
    }
  }

  static double calculatePriceWithTax(double priceTaxExcl, dynamic taxGroupId) {
    final rate = taxRateForGroup(taxGroupId);
    return priceTaxExcl * (1 + rate / 100);
  }

  static String buildProductImageUrl(
    dynamic imageId, {
    String size = 'home_default',
  }) {
    final idStr = imageId?.toString().trim() ?? '';
    if (idStr.isEmpty || idStr == '0') return '';
    final path = idStr.split('').join('/');
    return '$baseUrl/img/p/$path/$idStr-$size.jpg';
  }

  static String categoryImageJpg(String categoryId) =>
      '$baseUrl/img/c/$categoryId.jpg';

  static String categoryImagePng(String categoryId) =>
      '$baseUrl/img/c/$categoryId.png';

  /// Extrae listas de respuestas JSON de PrestaShop (maneja `[]` cuando no hay resultados)
  static List<dynamic> extractPrestashopList(
    dynamic decoded,
    String pluralKey,
    String singularKey,
  ) {
    if (decoded is! Map<String, dynamic>) return [];
    final plural = decoded[pluralKey];
    if (plural is List) return plural;
    if (plural is Map && plural[singularKey] is List) {
      return plural[singularKey] as List<dynamic>;
    }
    final singular = decoded[singularKey];
    if (singular is List) return singular;
    return [];
  }

  // ═══════════════════════════════════════════════════════════
  // CONSULTAS DE SOLO LECTURA A PRESTASHOP
  // ═══════════════════════════════════════════════════════════

  /// Carga categorías principales activas (hijas de categoría raíz 2) con caché.
  static Future<List<Map<String, dynamic>>> fetchRootCategories({
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh &&
        _cachedRootCategories != null &&
        _categoriesCachedAt != null &&
        DateTime.now().difference(_categoriesCachedAt!) < _categoriesCacheTtl) {
      return List<Map<String, dynamic>>.from(_cachedRootCategories!);
    }

    final url = Uri.parse(
      '$apiBaseUrl/categories?ws_key=$apiKey&output_format=JSON'
      '&display=[id,name,id_parent]&filter[id_parent]=2&filter[active]=1',
    );

    final resp = await http.get(url).timeout(defaultTimeout);
    if (resp.statusCode != 200) {
      throw Exception('Error HTTP ${resp.statusCode}');
    }

    final decoded = json.decode(resp.body);
    final items = extractPrestashopList(decoded, 'categories', 'category');

    final List<Map<String, dynamic>> parsed = [];
    for (final it in items) {
      if (it is Map<String, dynamic>) {
        final id = (it['id'] ?? it['id_category'] ?? it['category_id'])
            ?.toString();
        if (id != null && id.isNotEmpty) {
          final name = extractName(
            it['name'] ?? it['category_name'],
            fallback: 'Categoría',
          );
          parsed.add({
            'id': id,
            'name': name,
            'imageJpg': categoryImageJpg(id),
            'imagePng': categoryImagePng(id),
          });
        }
      }
    }

    _cachedRootCategories = parsed;
    _categoriesCachedAt = DateTime.now();
    return List<Map<String, dynamic>>.from(parsed);
  }

  /// Obtiene el stock disponible de un solo producto (SOLO LECTURA).
  static Future<int> getAvailableStock(int productId) async {
    final map = await getStocksForProducts([productId]);
    return map[productId] ?? 0;
  }

  /// Obtiene el stock disponible para un conjunto de IDs en lotes seguros (SOLO LECTURA).
  static Future<Map<int, int>> getStocksForProducts(List<int> productIds) async {
    final uniqueIds = productIds.where((id) => id > 0).toSet().toList();
    if (uniqueIds.isEmpty) return {};

    final Map<int, int> stockMap = {};
    const int chunkSize = 80;

    final List<Future<void>> tasks = [];
    for (int i = 0; i < uniqueIds.length; i += chunkSize) {
      final chunk = uniqueIds.sublist(
        i,
        i + chunkSize > uniqueIds.length ? uniqueIds.length : i + chunkSize,
      );

      tasks.add(() async {
        final filter = '[${chunk.join('|')}]';
        final url = Uri.parse(
          '$apiBaseUrl/stock_availables?ws_key=$apiKey&output_format=JSON'
          '&display=[id_product,id_product_attribute,quantity]'
          '&filter[id_product]=$filter',
        );

        try {
          final res = await http.get(url).timeout(defaultTimeout);
          if (res.statusCode != 200) return;

          final decoded = jsonDecode(res.body);
          final stocks = extractPrestashopList(
            decoded,
            'stock_availables',
            'stock_available',
          );

          for (final stock in stocks) {
            if (stock is! Map<String, dynamic>) continue;
            final productId = parseInt(stock['id_product']);
            final attrId = parseInt(stock['id_product_attribute']);
            final quantity = parseInt(stock['quantity']);

            // En PrestaShop, id_product_attribute == 0 contiene el stock total del producto
            if (attrId == 0) {
              stockMap[productId] = quantity;
            } else if (!stockMap.containsKey(productId)) {
              stockMap[productId] = (stockMap[productId] ?? 0) + quantity;
            }
          }
        } catch (e) {
          debugPrint('Error consultando stock en lote: $e');
        }
      }());
    }

    await Future.wait(tasks);
    return stockMap;
  }

  /// Búsqueda en servidor sobre TODO el catálogo de PrestaShop con paginación.
  static Future<List<Map<String, dynamic>>> searchProducts({
    required String query,
    int offset = 0,
    int limit = 30,
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return [];

    final encodedQuery = Uri.encodeQueryComponent(trimmed);
    final url = Uri.parse(
      '$apiBaseUrl/products?ws_key=$apiKey&output_format=JSON'
      '&display=[id,name,price,id_default_image,id_tax_rules_group]'
      '&filter[active]=1'
      '&filter[name]=%[$encodedQuery]%'
      '&limit=$offset,$limit',
    );

    final response = await http.get(url).timeout(defaultTimeout);
    if (response.statusCode != 200) {
      throw Exception('Error HTTP ${response.statusCode}');
    }

    final decoded = jsonDecode(response.body);
    final rawProducts = extractPrestashopList(decoded, 'products', 'product');
    if (rawProducts.isEmpty) return [];

    final List<int> ids = [];
    final List<Map<String, dynamic>> parsed = [];

    for (final p in rawProducts) {
      if (p is! Map<String, dynamic>) continue;
      final id = parseInt(p['id']);
      if (id <= 0) continue;
      ids.add(id);

      final name = extractName(p['name']);
      final priceExcl = parseDouble(p['price']);
      final taxRate = taxRateForGroup(p['id_tax_rules_group']);
      final priceIncl = priceExcl * (1 + taxRate / 100);
      final imageUrl = buildProductImageUrl(p['id_default_image']);

      parsed.add({
        'id': id,
        'name': name,
        'priceExcl': priceExcl,
        'price': priceIncl,
        'taxRate': taxRate,
        'image': imageUrl,
      });
    }

    final stockMap = await getStocksForProducts(ids);

    for (final item in parsed) {
      final stockQty = stockMap[item['id']] ?? 0;
      item['stockQuantity'] = stockQty;
      item['isAvailable'] = stockQty > 0;
    }

    return parsed;
  }
}
