import '../../../core/core.dart';

/// Profile, addresses and wishlist of the signed-in user.
class UserService {
  UserService(this._api);
  final ApiClient _api;

  Future<UserModel> updateProfile({required String name, String? phone, String? avatar}) async {
    final json = await _api.patch('/users/me', data: {
      'name': name,
      if (phone != null && phone.isNotEmpty) 'phone': phone,
      if (avatar != null && avatar.isNotEmpty) 'avatar': avatar,
    });
    return UserModel.fromJson(asMap(asMap(json['data'])['user']));
  }

  List<Address> _addresses(Map<String, dynamic> json) =>
      asMapList(asMap(json['data'])['addresses']).map(Address.fromJson).toList();

  Future<List<Address>> addresses() async {
    try {
      return _addresses(await _api.get('/users/me/addresses'));
    } catch (_) {
      return const [];
    }
  }

  Future<List<Address>> addAddress(Address a) async => _addresses(await _api.post('/users/me/addresses', data: a.toJson()));
  Future<List<Address>> updateAddress(Address a) async =>
      _addresses(await _api.patch('/users/me/addresses/${a.id}', data: a.toJson()));
  Future<List<Address>> deleteAddress(String id) async => _addresses(await _api.delete('/users/me/addresses/$id'));

  List<Product> _products(Map<String, dynamic> json) =>
      asMapList(asMap(json['data'])['products']).map(Product.fromJson).toList();

  Future<List<Product>> wishlist() async {
    try {
      return _products(await _api.get('/users/me/wishlist'));
    } catch (_) {
      return const [];
    }
  }

  Future<List<Product>> addToWishlist(String productId) async => _products(await _api.put('/users/me/wishlist/$productId'));
  Future<List<Product>> removeFromWishlist(String productId) async => _products(await _api.delete('/users/me/wishlist/$productId'));
}
