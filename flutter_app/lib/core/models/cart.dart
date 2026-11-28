import 'json_utils.dart';

class CartItem {
  const CartItem({
    required this.id,
    required this.productId,
    required this.name,
    required this.quantity,
    required this.unitPrice,
    required this.lineTotal,
    required this.stock,
    required this.available,
    this.image,
    this.variantLabel,
    this.message,
  });

  final String id;
  final String productId;
  final String name;
  final String? image;
  final String? variantLabel;
  final int quantity;
  final double unitPrice;
  final double lineTotal;
  final int stock;
  final bool available;
  final String? message;

  factory CartItem.fromJson(Map<String, dynamic> j) {
    final p = asMap(j['product']);
    final v = j['variant'] is Map<String, dynamic> ? j['variant'] as Map<String, dynamic> : null;
    final label = v == null
        ? null
        : [v['color'], v['size']].whereType<String>().where((s) => s.isNotEmpty).join(' / ');
    return CartItem(
      id: j['_id'] as String,
      productId: (p['_id'] ?? '') as String,
      name: (p['name'] ?? 'Unavailable item') as String,
      image: p['image'] as String?,
      variantLabel: label,
      quantity: toI(j['quantity']),
      unitPrice: toD(j['unitPrice']),
      lineTotal: toD(j['lineTotal']),
      stock: toI(j['stock']),
      available: j['available'] == true,
      message: j['message'] as String?,
    );
  }
}

class Cart {
  const Cart({
    required this.items,
    required this.itemsCount,
    required this.subtotal,
    required this.shippingPrice,
    required this.taxPrice,
    required this.total,
  });

  final List<CartItem> items;
  final int itemsCount;
  final double subtotal;
  final double shippingPrice;
  final double taxPrice;
  final double total;

  bool get isEmpty => items.isEmpty;
  bool get hasUnavailable => items.any((i) => !i.available);

  factory Cart.fromJson(Map<String, dynamic> j) {
    final sub = toD(j['subtotal']);
    // Fixed shipping fee: $0.50
    const shipping = 0.50;
    final tax = toD(j['taxPrice']);
    return Cart(
      items: asMapList(j['items']).map(CartItem.fromJson).toList(),
      itemsCount: toI(j['itemsCount']),
      subtotal: sub,
      shippingPrice: shipping,
      taxPrice: tax,
      total: sub + shipping + tax,
    );
  }
}
