import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/paged.dart';
import '../network/api_exception.dart';

class PagedState<T> extends Equatable {
  PagedState({
    List<T>? items,
    this.page = 0,
    this.pages = 1,
    this.total = 0,
    this.isLoading = false,
    this.error,
    Map<String, dynamic>? query,
  })  : items = items ?? <T>[],
        query = query ?? <String, dynamic>{};

  final List<T> items;
  final int page;
  final int pages;
  final int total;
  final bool isLoading;
  final String? error;
  final Map<String, dynamic> query;

  bool get hasMore => page < pages;

  PagedState<T> copyWith({
    List<T>? items,
    int? page,
    int? pages,
    int? total,
    bool? isLoading,
    String? error,
    bool clearError = false,
    Map<String, dynamic>? query,
  }) =>
      PagedState<T>(
        items: items ?? this.items,
        page: page ?? this.page,
        pages: pages ?? this.pages,
        total: total ?? this.total,
        isLoading: isLoading ?? this.isLoading,
        error: clearError ? null : (error ?? this.error),
        query: query ?? this.query,
      );

  @override
  List<Object?> get props => [items, page, pages, total, isLoading, error, query];
}

/// Paginated list with a query (search / filters).
///  - loadPage(n): replaces the list (admin tables)
///  - loadMore():  appends the next page (infinite scroll)
class PagedCubit<T> extends Cubit<PagedState<T>> {
  PagedCubit(this._fetch, {this.limit = 20, Map<String, dynamic>? query})
      : super(PagedState<T>(query: query));

  final Future<PagedResult<T>> Function(Map<String, dynamic> query) _fetch;
  final int limit;

  Map<String, dynamic> _params(int page) => {...state.query, 'page': page, 'limit': limit};

  Future<void> loadPage(int page) async {
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      final r = await _fetch(_params(page));
      emit(state.copyWith(items: r.items, page: r.page, pages: r.pages, total: r.total, isLoading: false));
    } on ApiException catch (e) {
      emit(state.copyWith(isLoading: false, error: e.message));
    } catch (_) {
      emit(state.copyWith(isLoading: false, error: 'Something went wrong. Please try again.'));
    }
  }

  Future<void> refresh() => loadPage(1);

  Future<void> reloadCurrent() => loadPage(state.page == 0 ? 1 : state.page);

  Future<void> loadMore() async {
    if (state.isLoading || !state.hasMore) return;
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      final r = await _fetch(_params(state.page + 1));
      emit(state.copyWith(
        items: [...state.items, ...r.items],
        page: r.page,
        pages: r.pages,
        total: r.total,
        isLoading: false,
      ));
    } on ApiException catch (e) {
      emit(state.copyWith(isLoading: false, error: e.message));
    } catch (_) {
      emit(state.copyWith(isLoading: false, error: 'Something went wrong. Please try again.'));
    }
  }

  /// Replaces the query (search/filter) and reloads from page 1.
  Future<void> setQuery(Map<String, dynamic> query) {
    emit(PagedState<T>(query: query, isLoading: true));
    return loadPage(1);
  }
}
