import 'package:equatable/equatable.dart';
import 'json_utils.dart';

class Category extends Equatable {
  const Category({
    required this.id,
    required this.name,
    this.slug = '',
    this.parentId,
    this.description,
    this.imageUrl,
    this.isActive = true,
    this.sortOrder = 0,
    this.productCount = 0,
    this.children = const [],
  });

  final String id;
  final String name;
  final String slug;
  final String? parentId;
  final String? description;
  final String? imageUrl;
  final bool isActive;
  final int sortOrder;
  final int productCount;
  final List<Category> children;

  bool get isRoot => parentId == null;

  factory Category.fromJson(Map<String, dynamic> j) {
    final parent = j['parent'];
    final img = j['image'];
    final imgUrl = img is Map ? img['url'] as String? : img is String ? img as String? : null;
    return Category(
      id: j['_id'] as String,
      name: (j['name'] ?? '') as String,
      slug: (j['slug'] ?? '') as String,
      parentId: parent is Map ? parent['_id'] as String? : parent as String?,
      description: j['description'] as String?,
      imageUrl: imgUrl,
      isActive: j['isActive'] != false,
      sortOrder: toI(j['sortOrder']),
      productCount: toI(j['productCount']),
      children: asMapList(j['children']).map(Category.fromJson).toList(),
    );
  }

  /// A product's `category` can be a populated object or a bare id.
  static Category? fromRef(dynamic v) {
    if (v is Map<String, dynamic>) return Category.fromJson(v);
    if (v is String) return Category(id: v, name: '');
    return null;
  }

  @override
  List<Object?> get props => [id, name, slug, parentId, description, imageUrl, isActive, sortOrder, productCount, children];
}
