import '../../../core/core.dart';

/// Talks to /auth/* and owns the token lifecycle.
class AuthService {
  AuthService(this._api, this._tokenStorage);

  final ApiClient _api;
  final TokenStorage _tokenStorage;

  Future<UserModel> login({required String email, required String password, bool asAdmin = false, String? token}) async {
    final json = await _api.post(
      asAdmin ? ApiEndpoints.adminLogin : ApiEndpoints.login,
      data: {
        'email': email.trim(),
        'password': password,
        if (token != null && token.isNotEmpty) 'token': token.trim(),
      },
      skipAuth: true,
    );
    if (json['require2FA'] == true) {
      throw ApiException('GOOGLE_2FA_REQUIRED');
    }
    return _saveSession(json);
  }

  Future<UserModel> signup({
    required String name,
    required String email,
    required String password,
    String? phone,
  }) async {
    final json = await _api.post(
      ApiEndpoints.signup,
      data: {
        'name': name.trim(),
        'email': email.trim(),
        'password': password,
        if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
      },
      skipAuth: true,
    );
    return _saveSession(json);
  }

  Future<Map<String, dynamic>> sendOtp(String target, {String type = 'auth'}) async {
    final json = await _api.post(
      '/auth/send-otp',
      data: {'target': target.trim(), 'type': type},
      skipAuth: true,
    );
    return asMap(json['data']);
  }

  Future<UserModel> verifyOtp(String target, String code) async {
    final json = await _api.post(
      '/auth/verify-otp',
      data: {'target': target.trim(), 'code': code.trim()},
      skipAuth: true,
    );
    return _saveSession(json);
  }

  /// On app start: if a token is stored, ask the server who we are.
  Future<UserModel?> restoreSession() async {
    final token = await _tokenStorage.read();
    if (token == null || token.isEmpty) return null;
    final json = await _api.get(ApiEndpoints.me);
    return UserModel.fromJson(asMap(asMap(json['data'])['user']));
  }

  Future<void> logout() => _tokenStorage.clear();

  Future<UserModel> _saveSession(Map<String, dynamic> json) async {
    final token = json['token'] as String;
    final user = UserModel.fromJson(asMap(asMap(json['data'])['user']));
    await _tokenStorage.save(token);
    return user;
  }
}
