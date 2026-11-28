import 'package:equatable/equatable.dart';

enum UserRole { customer, admin }

class UserModel extends Equatable {
  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.phone,
    this.avatar,
  });

  final String id;
  final String name;
  final String email;
  final UserRole role;
  final String? phone;
  final String? avatar;

  bool get isAdmin => role == UserRole.admin;

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
        id: json['_id'] as String,
        name: json['name'] as String,
        email: json['email'] as String,
        role: json['role'] == 'admin' ? UserRole.admin : UserRole.customer,
        phone: json['phone'] as String?,
        avatar: json['avatar'] as String?,
      );

  @override
  List<Object?> get props => [id, name, email, role, phone, avatar];
}
