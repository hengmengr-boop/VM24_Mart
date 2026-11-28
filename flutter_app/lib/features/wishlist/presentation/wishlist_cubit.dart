import '../../../core/core.dart';
import '../../profile/data/user_service.dart';

class WishlistCubit extends AsyncCubit<List<Product>> {
  WishlistCubit(UserService service)
      : _service = service,
        super(service.wishlist) {
    setData(const []);
    load(silent: true);
  }

  final UserService _service;

  bool contains(String productId) => (state.data ?? const <Product>[]).any((p) => p.id == productId);

  /// Errors return null on success or message on fail.
  Future<String?> toggle(Product product) async {
    try {
      final list = contains(product.id)
          ? await _service.removeFromWishlist(product.id)
          : await _service.addToWishlist(product.id);
      setData(list);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Something went wrong. Please try again.';
    }
  }
}
