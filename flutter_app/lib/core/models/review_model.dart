import 'package:equatable/equatable.dart';

class ReviewModel extends Equatable {
  const ReviewModel({
    required this.id,
    required this.productId,
    required this.userId,
    required this.userName,
    required this.rating,
    required this.comment,
    required this.createdAt,
  });

  final String id;
  final String productId;
  final String userId;
  final String userName;
  final int rating;
  final String comment;
  final String createdAt;

  factory ReviewModel.fromJson(Map<String, dynamic> json) => ReviewModel(
        id: json['_id'] as String,
        productId: json['product'] as String,
        userId: json['user'] as String,
        userName: json['userName'] as String? ?? 'Customer',
        rating: (json['rating'] as num).toInt(),
        comment: json['comment'] as String,
        createdAt: json['createdAt'] as String? ?? '',
      );

  @override
  List<Object?> get props => [id, productId, userId, userName, rating, comment, createdAt];
}
