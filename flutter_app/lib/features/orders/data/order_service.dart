import '../../../core/core.dart';

class OrderService {
  OrderService(this._api);
  final ApiClient _api;

  Order _one(Map<String, dynamic> json) => Order.fromJson(asMap(asMap(json['data'])['order']));

  Future<Order> placeOrder({String? addressId, Address? address, String paymentMethod = 'cod'}) async {
    final json = await _api.post(ApiEndpoints.orders, data: {
      'paymentMethod': paymentMethod,
      if (addressId != null) 'addressId': addressId else 'shippingAddress': address!.toJson(),
    });
    return _one(json);
  }

  Future<PagedResult<Order>> myOrders({int page = 1, int limit = 50}) async => pagedFrom(
        await _api.get('${ApiEndpoints.orders}/my', query: {'page': page, 'limit': limit}),
        'orders',
        Order.fromJson,
      );

  Future<Order> cancel(String id, {String? reason}) async => _one(await _api.patch(
        '${ApiEndpoints.orders}/$id/cancel',
        data: {if (reason != null && reason.isNotEmpty) 'reason': reason},
      ));
}
