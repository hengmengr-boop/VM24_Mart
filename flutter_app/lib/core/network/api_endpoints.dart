/// All endpoint paths in one place (relative to Env.baseUrl).
class ApiEndpoints {
  ApiEndpoints._();

  // Auth
  static const login = '/auth/login';
  static const adminLogin = '/auth/admin/login';
  static const signup = '/auth/signup';
  static const me = '/auth/me';

  // Added in later steps
  static const categories = '/categories';
  static const products = '/products';
  static const cart = '/cart';
  static const orders = '/orders';
}
