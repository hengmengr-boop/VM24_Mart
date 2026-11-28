import 'package:equatable/equatable.dart';
import 'category.dart';
import 'json_utils.dart';

class ProductImage extends Equatable {
  const ProductImage({required this.id, required this.url});
  final String id;
  final String url;

  factory ProductImage.fromJson(Map<String, dynamic> j) =>
      ProductImage(id: (j['_id'] ?? '') as String, url: (j['url'] ?? '') as String);

  @override
  List<Object?> get props => [id, url];
}

class Variant extends Equatable {
  const Variant({required this.id, this.sku, this.size, this.color, this.price, this.stock = 0});
  final String id;
  final String? sku;
  final String? size;
  final String? color;
  final double? price; // optional override of the product price
  final int stock;

  String get label =>
      [color, size].whereType<String>().where((s) => s.isNotEmpty).join(' / ');

  factory Variant.fromJson(Map<String, dynamic> j) => Variant(
        id: j['_id'] as String,
        sku: j['sku'] as String?,
        size: j['size'] as String?,
        color: j['color'] as String?,
        price: j['price'] == null ? null : toD(j['price']),
        stock: toI(j['stock']),
      );

  @override
  List<Object?> get props => [id, sku, size, color, price, stock];
}

class Product extends Equatable {
  const Product({
    required this.id,
    required this.name,
    required this.slug,
    required this.description,
    required this.price,
    this.discountPrice,
    this.brand,
    this.sku,
    this.category,
    this.subCategory,
    this.images = const [],
    this.variants = const [],
    this.stock = 0,
    this.totalStock = 0,
    this.lowStockThreshold = 5,
    this.ratingAverage = 0,
    this.ratingCount = 0,
    this.tags = const [],
    this.isFeatured = false,
    this.isActive = true,
  });

  final String id;
  final String name;
  final String slug;
  final String description;
  final String? brand;
  final String? sku;
  final double price;
  final double? discountPrice;
  final Category? category;
  final Category? subCategory;
  final List<ProductImage> images;
  final List<Variant> variants;
  final int stock;
  final int totalStock;
  final int lowStockThreshold;
  final double ratingAverage;
  final int ratingCount;
  final List<String> tags;
  final bool isFeatured;
  final bool isActive;

  bool get hasVariants => variants.isNotEmpty;
  bool get inStock => totalStock > 0;
  bool get isLowStock => totalStock <= lowStockThreshold;
  String? get mainImage => images.isEmpty ? null : images.first.url;

  double get finalPrice =>
      (discountPrice != null && discountPrice! > 0 && discountPrice! < price) ? discountPrice! : price;
  bool get hasDiscount => finalPrice < price;
  int get discountPercent => hasDiscount ? (((price - finalPrice) / price) * 100).round() : 0;

  /// Same rule as the backend: a variant price overrides the product price.
  double priceFor(Variant? v) => v?.price ?? finalPrice;

  factory Product.fromJson(Map<String, dynamic> j) {
    final variants = asMapList(j['variants']).map(Variant.fromJson).toList();
    final stock = toI(j['stock']);
    final ratings = asMap(j['ratings']);
    return Product(
      id: j['_id'] as String,
      name: (j['name'] ?? '') as String,
      slug: (j['slug'] ?? '') as String,
      description: (j['description'] ?? '') as String,
      brand: j['brand'] as String?,
      sku: j['sku'] as String?,
      price: toD(j['price']),
      discountPrice: j['discountPrice'] == null ? null : toD(j['discountPrice']),
      category: Category.fromRef(j['category']),
      subCategory: Category.fromRef(j['subCategory']),
      images: asMapList(j['images']).map(ProductImage.fromJson).toList(),
      variants: variants,
      stock: stock,
      totalStock: j['totalStock'] != null
          ? toI(j['totalStock'])
          : (variants.isNotEmpty ? variants.fold<int>(0, (a, v) => a + v.stock) : stock),
      lowStockThreshold: j['lowStockThreshold'] == null ? 5 : toI(j['lowStockThreshold']),
      ratingAverage: toD(ratings['average']),
      ratingCount: toI(ratings['count']),
      tags: (j['tags'] is List) ? (j['tags'] as List).map((e) => e.toString()).toList() : const [],
      isFeatured: j['isFeatured'] == true,
      isActive: j['isActive'] != false,
    );
  }

  @override
  List<Object?> get props => [id, name, price, discountPrice, images, variants, stock, totalStock, isActive, isFeatured];
}

class ProductDetail {
  const ProductDetail({required this.product, required this.related});
  final Product product;
  final List<Product> related;
}

class HomeData {
  const HomeData({required this.categories, required this.featured, required this.latest});
  final List<Category> categories;
  final List<Product> featured;
  final List<Product> latest;
}
