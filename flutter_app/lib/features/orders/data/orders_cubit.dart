import '../../../core/core.dart';
import 'order_service.dart';

class OrdersCubit extends AsyncCubit<List<Order>> {
  OrdersCubit(OrderService service) : super(() async => (await service.myOrders()).items);
}
