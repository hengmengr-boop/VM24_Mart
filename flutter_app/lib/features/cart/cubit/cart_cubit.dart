import '../../../core/core.dart';
import '../data/cart_service.dart';

/// Cart actions return an error message (or null on success) so the UI can show a snackbar.
class CartCubit extends AsyncCubit<Cart> {
  CartCubit(CartService service)
      : _service = service,
        super(service.getCart) {
    setData(const Cart(items: [], itemsCount: 0, subtotal: 0, shippingPrice: 0, taxPrice: 0, total: 0));
    load(silent: true);
  }

  final CartService _service;

  Future<String?> _run(Future<Cart> Function() action) async {
    try {
      setData(await action());
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Something went wrong. Please try again.';
    }
  }

  Future<String?> add(String productId, {String? variantId, int quantity = 1}) =>
      _run(() => _service.addItem(productId, variantId, quantity));

  Future<String?> setQuantity(String itemId, int quantity) => _run(() => _service.updateItem(itemId, quantity));

  Future<String?> remove(String itemId) => _run(() => _service.removeItem(itemId));

  Future<String?> clear() async {
    try {
      await _service.clear();
      await load(silent: true);
      return null;
    } on ApiException catch (e) {
      return e.message;
    }
  }
}
