import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../network/api_exception.dart';

enum Load { initial, loading, success, failure }

/// Generic "load something from the API" state.
class AsyncState<T> extends Equatable {
  const AsyncState({this.status = Load.initial, this.data, this.error});

  final Load status;
  final T? data;
  final String? error;

  bool get isLoading => status == Load.loading;

  @override
  List<Object?> get props => [status, data, error];
}

/// A Cubit that loads one value. Old data stays visible while refreshing.
class AsyncCubit<T> extends Cubit<AsyncState<T>> {
  AsyncCubit(this._loader) : super(const AsyncState());

  final Future<T> Function() _loader;

  Future<void> load({bool silent = false}) async {
    if (!silent) emit(AsyncState<T>(status: Load.loading, data: state.data));
    try {
      final result = await _loader();
      emit(AsyncState<T>(status: Load.success, data: result));
    } on ApiException catch (e) {
      emit(AsyncState<T>(status: Load.failure, data: state.data, error: e.message));
    } catch (_) {
      emit(AsyncState<T>(status: Load.failure, data: state.data, error: 'Something went wrong. Please try again.'));
    }
  }

  void setData(T data) => emit(AsyncState<T>(status: Load.success, data: data));
}
