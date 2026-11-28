import 'core/core.dart';
import 'features/admin/data/admin_service.dart';
import 'features/auth/data/auth_service.dart';
import 'features/cart/data/cart_service.dart';
import 'features/catalog/data/catalog_service.dart';
import 'features/orders/data/order_service.dart';
import 'features/profile/data/user_service.dart';
import 'features/services/aba_payment_service.dart';

/// Builds every service once and shares them through RepositoryProvider.
class AppServices {
  AppServices._({
    required this.api,
    required this.auth,
    required this.catalog,
    required this.cart,
    required this.orders,
    required this.users,
    required this.admin,
    required this.abaPayment,
  });

  final ApiClient api;
  final AuthService auth;
  final CatalogService catalog;
  final CartService cart;
  final OrderService orders;
  final UserService users;
  final AdminService admin;
  final AbaPaymentService abaPayment;

  factory AppServices.create() {
    final storage = TokenStorage();
    final api = ApiClient(storage);
    return AppServices._(
      api: api,
      auth: AuthService(api, storage),
      catalog: CatalogService(api),
      cart: CartService(api),
      orders: OrderService(api),
      users: UserService(api),
      admin: AdminService(api),
      abaPayment: AbaPaymentService(api),
    );
  }
}
