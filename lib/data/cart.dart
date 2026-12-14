import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class CartItem {
  final int id;
  final String name;

  final double priceTaxExcl; // precio sin IVA
  final double priceTaxIncl; // precio con IVA
  final double taxRate; // porcentaje del IVA aplicado

  int quantity;
  final String image;

  CartItem({
    required this.id,
    required this.name,
    required this.priceTaxExcl,
    required this.priceTaxIncl,
    required this.taxRate,
    required this.quantity,
    required this.image,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'priceTaxExcl': priceTaxExcl,
        'priceTaxIncl': priceTaxIncl,
        'taxRate': taxRate,
        'quantity': quantity,
        'image': image,
      };

  factory CartItem.fromJson(Map<String, dynamic> json) => CartItem(
        id: (json['id'] as num).toInt(),
        name: json['name']?.toString() ?? 'Producto',
        priceTaxExcl: (json['priceTaxExcl'] as num?)?.toDouble() ?? 0.0,
        priceTaxIncl: (json['priceTaxIncl'] as num?)?.toDouble() ?? 0.0,
        taxRate: (json['taxRate'] as num?)?.toDouble() ?? 0.0,
        quantity: (json['quantity'] as num?)?.toInt() ?? 1,
        image: json['image']?.toString() ?? '',
      );
}

/// Gestión del carrito local.
///
/// IMPORTANTE: El carrito NO modifica el stock real en PrestaShop; únicamente
/// valida el stock disponible en modo lectura. PrestaShop descuenta el stock
/// cuando el cliente completa el pago en la tienda web.
class Cart {
  static List<CartItem> items = [];
  static const _cartKey = 'CART_DATA';
  static const _timeKey = 'CART_TIMESTAMP';
  static bool _loaded = false;

  static Future<void> saveCart() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = items.map((e) => e.toJson()).toList();
    await prefs.setString(_cartKey, jsonEncode(jsonList));
    await prefs.setInt(_timeKey, DateTime.now().millisecondsSinceEpoch);
  }

  static Future<void> loadCart({bool forceReload = false}) async {
    if (_loaded && !forceReload) return;
    final prefs = await SharedPreferences.getInstance();
    final dataString = prefs.getString(_cartKey);

    if (dataString != null && dataString.isNotEmpty) {
      try {
        final List decoded = jsonDecode(dataString);
        items = decoded
            .whereType<Map<String, dynamic>>()
            .map((e) => CartItem.fromJson(e))
            .where((item) => item.id > 0 && item.quantity > 0)
            .toList();
      } catch (_) {
        items = [];
      }
    } else {
      items = [];
    }
    _loaded = true;
  }

  static int quantityOf(int productId) {
    final index = items.indexWhere((e) => e.id == productId);
    return index >= 0 ? items[index].quantity : 0;
  }

  static int get totalItems => items.fold(0, (sum, e) => sum + e.quantity);

  static Future<void> addItem(CartItem item) async {
    await loadCart();
    final index = items.indexWhere((e) => e.id == item.id);

    if (index >= 0) {
      items[index].quantity += item.quantity;
    } else {
      items.add(item);
    }

    await saveCart();
  }

  static Future<void> updateQuantity(int productId, int newQuantity) async {
    await loadCart();
    final index = items.indexWhere((e) => e.id == productId);
    if (index < 0) return;

    if (newQuantity <= 0) {
      items.removeAt(index);
    } else {
      items[index].quantity = newQuantity;
    }

    await saveCart();
  }

  static Future<void> removeItem(int id) async {
    await loadCart();
    items.removeWhere((e) => e.id == id);

    if (items.isEmpty) {
      await clear();
    } else {
      await saveCart();
    }
  }

  static Future<void> clear() async {
    items.clear();
    _loaded = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_cartKey);
    await prefs.remove(_timeKey);
  }

  static double totalPrice() {
    return items.fold(0, (sum, e) => sum + e.priceTaxIncl * e.quantity);
  }
}
