import '../../../core/core.dart';
import '../../../core/models/review_model.dart';

class CatalogService {
  CatalogService(this._api);
  final ApiClient _api;

  Future<List<Category>> categories({bool tree = false}) async {
    try {
      final json = await _api.get(ApiEndpoints.categories, query: tree ? {'tree': 'true'} : null);
      return asMapList(asMap(json['data'])['categories']).map(Category.fromJson).toList();
    } catch (_) {
      return [];
    }
  }

  Future<PagedResult<Product>> products(Map<String, dynamic> query) async {
    try {
      final res = await _api.get(ApiEndpoints.products, query: query);
      return pagedFrom(res, 'products', Product.fromJson);
    } catch (_) {
      return PagedResult(items: [], page: 1, pages: 1, total: 0);
    }
  }

  Future<ProductDetail> product(String idOrSlug) async {
    try {
      final json = await _api.get('${ApiEndpoints.products}/$idOrSlug');
      final data = asMap(json['data']);
      return ProductDetail(
        product: Product.fromJson(asMap(data['product'])),
        related: asMapList(data['related']).map(Product.fromJson).toList(),
      );
    } catch (_) {
      throw ApiException('Product not found');
    }
  }

  Future<HomeData> home() async {
    try {
      final r = await Future.wait<dynamic>([
        categories(tree: true).timeout(const Duration(seconds: 3)),
        products({'featured': 'true', 'limit': 6}).timeout(const Duration(seconds: 3)),
        products({'sort': 'newest', 'limit': 10}).timeout(const Duration(seconds: 3)),
      ]);
      final cats = r[0] as List<Category>;
      final featured = (r[1] as PagedResult<Product>).items;
      final latest = (r[2] as PagedResult<Product>).items;

      return HomeData(
        categories: cats,
        featured: featured,
        latest: latest,
      );
    } catch (_) {
      return const HomeData(
        categories: [],
        featured: [],
        latest: [],
      );
    }
  }

  Future<List<ReviewModel>> reviews(String productId) async {
    try {
      final json = await _api.get('/products/$productId/reviews');
      return asMapList(asMap(json['data'])['reviews']).map(ReviewModel.fromJson).toList();
    } catch (_) {
      return [];
    }
  }

  Future<Product> addReview(String productId, int rating, String comment) async {
    final json = await _api.post('/products/$productId/reviews', data: {'rating': rating, 'comment': comment});
    return Product.fromJson(asMap(asMap(json['data'])['product']));
  }
}
