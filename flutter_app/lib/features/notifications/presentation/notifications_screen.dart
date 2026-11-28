import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/localization/language_cubit.dart';
import '../data/notifications_cubit.dart';

class NotificationItem {
  const NotificationItem({
    required this.id,
    required this.titleKh,
    required this.titleEn,
    required this.bodyKh,
    required this.bodyEn,
    required this.time,
    required this.icon,
    required this.color,
    this.isRead = false,
  });

  final String id;
  final String titleKh;
  final String titleEn;
  final String bodyKh;
  final String bodyEn;
  final String time;
  final IconData icon;
  final Color color;
  final bool isRead;
}

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isKhmer = context.watch<LanguageCubit>().state == AppLang.khmer;

    return Scaffold(
      appBar: AppBar(
        title: Text(isKhmer ? 'ការជូនដំណឹង (Notifications)' : 'Notifications'),
        actions: [
          BlocBuilder<NotificationsCubit, List<NotificationItem>>(
            builder: (context, notifications) {
              if (notifications.isEmpty) return const SizedBox.shrink();
              return TextButton(
                onPressed: () {
                  context.read<NotificationsCubit>().clearAll();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(isKhmer ? 'បានលុបការជូនដំណឹងទាំងអស់' : 'All notifications cleared')),
                  );
                },
                child: Text(isKhmer ? 'សម្អាតទាំងអស់' : 'Clear all', style: const TextStyle(color: Colors.red)),
              );
            },
          ),
        ],
      ),
      body: BlocBuilder<NotificationsCubit, List<NotificationItem>>(
        builder: (context, notifications) {
          if (notifications.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.notifications_off_outlined, size: 64, color: theme.colorScheme.outline),
                  const SizedBox(height: 12),
                  Text(isKhmer ? 'គ្មានការជូនដំណឹង' : 'No notifications yet', style: theme.textTheme.titleMedium),
                ],
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: notifications.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final n = notifications[index];
              final title = isKhmer ? n.titleKh : n.titleEn;
              final body = isKhmer ? n.bodyKh : n.bodyEn;

              return Dismissible(
                key: Key(n.id),
                direction: DismissDirection.endToStart,
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 20),
                  decoration: BoxDecoration(
                    color: Colors.red,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Icon(Icons.delete_outline, color: Colors.white),
                ),
                onDismissed: (_) {
                  context.read<NotificationsCubit>().removeNotification(n.id);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(isKhmer ? 'បានលុបការជូនដំណឹង' : 'Notification deleted')),
                  );
                },
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0.0, end: 1.0),
                  duration: Duration(milliseconds: 300 + (index * 100)),
                  curve: Curves.easeOutBack,
                  builder: (context, value, child) {
                    return Transform.translate(
                      offset: Offset(0, 30 * (1 - value)),
                      child: Opacity(
                        opacity: value,
                        child: child,
                      ),
                    );
                  },
                  child: Card(
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                      side: BorderSide(
                        color: n.isRead
                            ? theme.colorScheme.outlineVariant.withValues(alpha: 0.4)
                            : n.color.withValues(alpha: 0.5),
                        width: n.isRead ? 1 : 1.5,
                      ),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(14),
                      leading: Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: n.color.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(n.icon, color: n.color, size: 24),
                      ),
                      title: Text(
                        title,
                        style: TextStyle(
                          fontWeight: n.isRead ? FontWeight.w600 : FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 4),
                          Text(body, style: TextStyle(color: theme.colorScheme.onSurfaceVariant, fontSize: 12.5)),
                          const SizedBox(height: 6),
                          Text(n.time, style: const TextStyle(color: Colors.grey, fontSize: 10)),
                        ],
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.close_rounded, size: 18, color: Colors.grey),
                        tooltip: 'Delete',
                        onPressed: () {
                          context.read<NotificationsCubit>().removeNotification(n.id);
                        },
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
