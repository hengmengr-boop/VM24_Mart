import '../../../core/core.dart';
import 'admin_service.dart';

class StatsCubit extends AsyncCubit<DashboardStats> {
  StatsCubit(this._service) : super(() => _service.stats());
  final AdminService _service;

  int? selectedMonth;
  int? selectedYear;

  Future<void> fetch({int? month, int? year, bool silent = false}) async {
    selectedMonth = month;
    selectedYear = year;
    if (!silent) emit(const AsyncState(status: Load.loading));
    try {
      final res = await _service.stats(month: month, year: year);
      emit(AsyncState(status: Load.success, data: res));
    } on ApiException catch (e) {
      emit(AsyncState(status: Load.failure, error: e.message));
    } catch (_) {
      emit(const AsyncState(status: Load.failure, error: 'Something went wrong.'));
    }
  }
}

class ReportsCubit extends AsyncCubit<ReportData> {
  ReportsCubit(this._service) : super(() => _service.reports());
  final AdminService _service;

  String? startDate;
  String? endDate;

  Future<void> fetch({String? startDate, String? endDate, bool silent = false}) async {
    this.startDate = startDate;
    this.endDate = endDate;
    if (!silent) emit(const AsyncState(status: Load.loading));
    try {
      final res = await _service.reports(startDate: startDate, endDate: endDate);
      emit(AsyncState(status: Load.success, data: res));
    } on ApiException catch (e) {
      emit(AsyncState(status: Load.failure, error: e.message));
    } catch (_) {
      emit(const AsyncState(status: Load.failure, error: 'Something went wrong.'));
    }
  }
}

class AdminCategoriesCubit extends AsyncCubit<List<Category>> {
  AdminCategoriesCubit(AdminService service) : super(service.categories);
}
