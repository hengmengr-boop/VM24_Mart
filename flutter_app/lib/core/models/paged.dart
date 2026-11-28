import 'json_utils.dart';

class PagedResult<T> {
  const PagedResult({required this.items, required this.page, required this.pages, required this.total});
  final List<T> items;
  final int page;
  final int pages;
  final int total;
}

/// Parses { pagination: {page, pages, total}, data: { <key>: [...] } }.
PagedResult<T> pagedFrom<T>(Map<String, dynamic> json, String key, T Function(Map<String, dynamic>) parse) {
  final p = asMap(json['pagination']);
  final list = asMapList(asMap(json['data'])[key]).map(parse).toList();
  return PagedResult<T>(
    items: list,
    page: toI(p['page']) == 0 ? 1 : toI(p['page']),
    pages: toI(p['pages']) == 0 ? 1 : toI(p['pages']),
    total: toI(p['total']),
  );
}
