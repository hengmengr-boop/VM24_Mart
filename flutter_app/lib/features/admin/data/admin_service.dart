import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/core.dart';

/// Everything the admin panel calls.
class AdminService {
  AdminService(this._api);
  final ApiClient _api;

  Map<String, dynamic> _data(Map<String, dynamic> json) => asMap(json['data']);

  // ---- dashboard ----
  Future<DashboardStats> stats({int? month, int? year}) async {
    final query = <String, dynamic>{};
    if (month != null) query['month'] = month;
    if (year != null) query['year'] = year;

    final json = await _api.get(
      '/admin/stats',
      query: query.isNotEmpty ? query : null,
    );
    return DashboardStats.fromJson(_data(json));
  }

  // ---- reports ----
  Future<ReportData> reports({String? startDate, String? endDate}) async {
    final query = <String, dynamic>{};
    if (startDate != null) query['startDate'] = startDate;
    if (endDate != null) query['endDate'] = endDate;

    final json = await _api.get(
      '/admin/reports',
      query: query.isNotEmpty ? query : null,
    );
    return ReportData.fromJson(_data(json));
  }

  // ---- clear cache ----
  Future<void> clearCache() async {
    await _api.post('/admin/clear-cache');
  }

  // ---- products ----
  Future<PagedResult<Product>> products(Map<String, dynamic> q) async =>
      pagedFrom(
        await _api.get('/products/admin/all', query: q),
        'products',
        Product.fromJson,
      );

  Future<List<Map<String, dynamic>>> stockMovements({
    int page = 1,
    int limit = 25,
  }) async {
    final json = await _api.get(
      '/admin/stock-movements',
      query: {'page': page, 'limit': limit},
    );
    return asMapList(_data(json)['movements']);
  }

  Product _product(Map<String, dynamic> json) =>
      Product.fromJson(asMap(_data(json)['product']));

  Future<Product> createProduct(Map<String, dynamic> body) async =>
      _product(await _api.post('/products', data: body));
  Future<Product> updateProduct(String id, Map<String, dynamic> body) async =>
      _product(await _api.patch('/products/$id', data: body));
  Future<void> deleteProduct(String id) async {
    await _api.delete('/products/$id');
  }

  Future<Product> uploadImages(String productId, List<XFile> files) async {
    final form = FormData();
    for (final f in files) {
      form.files.add(
        MapEntry(
          'images',
          MultipartFile.fromBytes(
            await f.readAsBytes(),
            filename: _filename(f),
          ),
        ),
      );
    }
    return _product(await _api.upload('/products/$productId/images', form));
  }

  Future<Product> deleteImage(String productId, String imageId) async =>
      _product(await _api.delete('/products/$productId/images/$imageId'));

  // The server validates the extension; make sure web blobs have one.
  String _filename(XFile f) {
    final n = f.name;
    final l = n.toLowerCase();
    if (l.endsWith('.jpg') ||
        l.endsWith('.jpeg') ||
        l.endsWith('.png') ||
        l.endsWith('.webp')) {
      return n;
    }
    final mime = f.mimeType ?? '';
    final ext =
        mime.contains('png') ? 'png' : (mime.contains('webp') ? 'webp' : 'jpg');
    return '$n.$ext';
  }

  // ---- categories ----
  Future<List<Category>> categories() async {
    final json = await _api.get('/categories/admin/all');
    return asMapList(_data(json)['categories']).map(Category.fromJson).toList();
  }

  Future<void> createCategory(Map<String, dynamic> body) async {
    await _api.post('/categories', data: body);
  }

  Future<void> updateCategory(String id, Map<String, dynamic> body) async {
    await _api.patch('/categories/$id', data: body);
  }

  Future<void> deleteCategory(String id) async {
    await _api.delete('/categories/$id');
  }

  Future<String> uploadCategoryImage(XFile file) async {
    final form = FormData();
    form.files.add(
      MapEntry(
        'images',
        MultipartFile.fromBytes(
          await file.readAsBytes(),
          filename: _filename(file),
        ),
      ),
    );
    final json = await _api.upload('/categories/upload', form);
    final data = json['data'];
    if (data is Map && data['url'] != null) return data['url'] as String;
    return asMap(json)['url'] as String;
  }

  // ---- orders ----
  Future<PagedResult<Order>> orders(Map<String, dynamic> q) async =>
      pagedFrom(await _api.get('/orders', query: q), 'orders', Order.fromJson);

  Future<Order> updateOrderStatus(
    String id,
    String status, {
    String? note,
    String? trackingNumber,
  }) async {
    final json = await _api.patch(
      '/orders/$id/status',
      data: {
        'status': status,
        if (note != null && note.isNotEmpty) 'note': note,
        if (trackingNumber != null && trackingNumber.isNotEmpty)
          'trackingNumber': trackingNumber,
      },
    );
    return Order.fromJson(asMap(_data(json)['order']));
  }

  // ---- users ----
  Future<PagedResult<AdminUser>> users(Map<String, dynamic> q) async =>
      pagedFrom(
        await _api.get('/users', query: q),
        'users',
        AdminUser.fromJson,
      );

  Future<void> setUserActive(String id, bool active) async {
    await _api.patch('/users/$id/status', data: {'isActive': active});
  }

  Future<void> creditUserWallet(String userId, double amount) async {
    await _api.patch('/users/$userId/wallet', data: {'amount': amount});
  }

  // ---- 2FA ----
  Future<Map<String, dynamic>> setup2FA() async {
    final json = await _api.post('/admin/2fa/setup');
    return asMap(json['data']);
  }

  Future<void> verify2FA(String token) async {
    await _api.post('/admin/2fa/verify', data: {'token': token});
  }
}
