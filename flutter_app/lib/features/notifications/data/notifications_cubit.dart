import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../presentation/notifications_screen.dart';

class NotificationsCubit extends Cubit<List<NotificationItem>> {
  NotificationsCubit()
      : super([
          const NotificationItem(
            id: '1',
            titleKh: 'ការបញ្ចុះតម្លៃរដូវក្តៅ ៥០%!',
            titleEn: 'Summer Sale 50% OFF!',
            bodyKh: 'រីករាយជាមួយការបញ្ចុះតម្លៃលើគ្រប់ផលិតផលស្បែកជើង និងកាបូបថ្ងៃនេះ។',
            bodyEn: 'Enjoy massive discounts across all footwear and bags today.',
            time: '10 mins ago',
            icon: Icons.local_offer_rounded,
            color: Color(0xFF39A85A),
          ),
          const NotificationItem(
            id: '2',
            titleKh: 'ការបញ្ជាទិញ #ORD-1024 កំពុងដឹកជញ្ជូន',
            titleEn: 'Order #ORD-1024 Out for Delivery',
            bodyKh: 'បុគ្គលិកដឹកជញ្ជូនរបស់យើងកំពុងយកទំនិញទៅកាន់អាសយដ្ឋានរបស់អ្នក។',
            bodyEn: 'Our delivery courier is on the way to your shipping address.',
            time: '2 hours ago',
            icon: Icons.local_shipping_rounded,
            color: Color(0xFF143D2B),
            isRead: true,
          ),
        ]);

  void addNotification({
    required String titleKh,
    required String titleEn,
    required String bodyKh,
    required String bodyEn,
    IconData icon = Icons.notifications_rounded,
    Color color = const Color(0xFF143D2B),
  }) {
    final newItem = NotificationItem(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      titleKh: titleKh,
      titleEn: titleEn,
      bodyKh: bodyKh,
      bodyEn: bodyEn,
      time: 'Just now',
      icon: icon,
      color: color,
    );
    emit([newItem, ...state]);
  }

  void markAllRead() {
    emit(state.map((n) => NotificationItem(
          id: n.id,
          titleKh: n.titleKh,
          titleEn: n.titleEn,
          bodyKh: n.bodyKh,
          bodyEn: n.bodyEn,
          time: n.time,
          icon: n.icon,
          color: n.color,
          isRead: true,
        )).toList());
  }

  void removeNotification(String id) {
    emit(state.where((n) => n.id != id).toList());
  }

  void clearAll() {
    emit([]);
  }
}
