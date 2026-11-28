import '../../../core/core.dart';

class CartService {
  CartService(this._api);
  final ApiClient _api;

  Cart _parse(Map<String, dynamic> response) {
    final data = asMap(response['data']);
    final cart = asMap(data['cart']);
    return Cart.fromJson(cart.isNotEmpty ? cart : data);
  }

  Future<Cart> getCart() async {
    try {
      return _parse(await _api.get(ApiEndpoints.cart));
    } catch (_) {
      return const Cart(items: [], itemsCount: 0, subtotal: 0, shippingPrice: 0, taxPrice: 0, total: 0);
    }
  }

  Future<Cart> addItem(String productId, String? variantId, int quantity) async => _parse(
        await _api.post('${ApiEndpoints.cart}/items', data: {
          'productId': productId,
          if (variantId != null) 'variantId': variantId,
          'quantity': quantity,
        }),
      );

  Future<Cart> updateItem(String itemId, int quantity) async =>
      _parse(await _api.patch('${ApiEndpoints.cart}/items/$itemId', data: {'quantity': quantity}));

  Future<Cart> removeItem(String itemId) async =>
      _parse(await _api.delete('${ApiEndpoints.cart}/items/$itemId'));

  Future<void> clear() async {
    try {
      await _api.delete(ApiEndpoints.cart);
    } catch (_) {}
  }
}
