import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/core.dart';
import '../admin/presentation/admin_banners_screen.dart';
import '../admin/presentation/admin_categories_screen.dart';
import '../admin/presentation/admin_orders_screen.dart';
import '../admin/presentation/admin_products_screen.dart';
import '../admin/presentation/admin_reports_screen.dart';
import '../admin/presentation/admin_settings_screen.dart';
import '../admin/presentation/admin_users_screen.dart';
import '../admin/presentation/dashboard_screen.dart';
import '../auth/bloc/auth_bloc.dart';
import '../notifications/data/notifications_cubit.dart';
import '../notifications/presentation/notifications_screen.dart';

class _NavItem {
  const _NavItem(this.label, this.icon, this.selectedIcon);
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// Responsive admin layout: side rail on wide screens, drawer on narrow ones.
class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _index = 0;

  static const _items = [
    _NavItem('Dashboard', Icons.dashboard_outlined, Icons.dashboard),
    _NavItem('Products', Icons.inventory_2_outlined, Icons.inventory_2),
    _NavItem('Categories', Icons.category_outlined, Icons.category),
    _NavItem('Orders', Icons.receipt_long_outlined, Icons.receipt_long),
    _NavItem('Customers', Icons.people_outline, Icons.people),
    _NavItem('Reports', Icons.bar_chart_outlined, Icons.bar_chart),
    _NavItem('Banners', Icons.image_outlined, Icons.image),
    _NavItem('Settings', Icons.settings_outlined, Icons.settings),
  ];

  Widget _page() {
    switch (_index) {
      case 0:
        return const DashboardScreen();
      case 1:
        return const AdminProductsScreen();
      case 2:
        return const AdminCategoriesScreen();
      case 3:
        return const AdminOrdersScreen();
      case 4:
        return const AdminUsersScreen();
      case 5:
        return const AdminReportsScreen();
      case 6:
        return const AdminBannersScreen();
      default:
        return const AdminSettingsScreen();
    }
  }

  Future<void> _logout() async {
    final ok = await confirmDialog(context, title: 'Sign out?', message: 'You will need to log in again.', confirm: 'Sign out');
    if (ok && mounted) context.read<AuthBloc>().add(const AuthLogoutRequested());
  }

  Widget _buildNotificationBell(BuildContext context) {
    return BlocBuilder<NotificationsCubit, List<NotificationItem>>(
      builder: (context, notifications) {
        final unread = notifications.where((n) => !n.isRead).length;
        return IconButton.filledTonal(
          tooltip: 'Notifications',
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const NotificationsScreen()),
          ),
          icon: unread > 0
              ? Badge(
                  label: Text('$unread', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 10)),
                  backgroundColor: const Color(0xFFE53935),
                  child: const Icon(Icons.notifications_outlined),
                )
              : const Icon(Icons.notifications_outlined),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.select((AuthBloc b) => b.state.user);
    final theme = Theme.of(context);

    return LayoutBuilder(
      builder: (context, box) {
        final wide = box.maxWidth >= 900;
        final extended = box.maxWidth >= 1200;
        final page = KeyedSubtree(key: ValueKey(_index), child: _page());

        if (!wide) {
          return Scaffold(
            appBar: AppBar(
              title: Text(_items[_index].label),
              actions: [
                _buildNotificationBell(context),
              ],
            ),
            drawer: Drawer(
              child: SafeArea(
                child: Column(
                  children: [
                    ListTile(
                      leading: CircleAvatar(child: Text((user?.name ?? 'A')[0].toUpperCase())),
                      title: Text(user?.name ?? 'Admin'),
                      subtitle: Text(user?.email ?? ''),
                    ),
                    const Divider(),
                    for (var i = 0; i < _items.length; i++)
                      ListTile(
                        leading: Icon(i == _index ? _items[i].selectedIcon : _items[i].icon),
                        title: Text(_items[i].label),
                        selected: i == _index,
                        onTap: () {
                          setState(() => _index = i);
                          Navigator.pop(context);
                        },
                      ),
                    const Spacer(),
                    ListTile(leading: const Icon(Icons.logout), title: const Text('Sign out'), onTap: _logout),
                  ],
                ),
              ),
            ),
            body: page,
          );
        }

        return Scaffold(
          body: Row(
            children: [
              NavigationRail(
                extended: extended,
                labelType: extended ? NavigationRailLabelType.none : NavigationRailLabelType.all,
                selectedIndex: _index,
                onDestinationSelected: (i) => setState(() => _index = i),
                leading: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.asset('image/icons.jpg', width: 32, height: 32, fit: BoxFit.cover),
                    ),
                    if (extended) ...[
                      const SizedBox(width: 10),
                      Text('Store Admin', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                    ],
                  ]),
                ),
                destinations: [
                  for (final item in _items)
                    NavigationRailDestination(icon: Icon(item.icon), selectedIcon: Icon(item.selectedIcon), label: Text(item.label)),
                ],
                trailing: Expanded(
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: extended
                          ? TextButton.icon(onPressed: _logout, icon: const Icon(Icons.logout), label: const Text('Sign out'))
                          : IconButton(tooltip: 'Sign out', onPressed: _logout, icon: const Icon(Icons.logout)),
                    ),
                  ),
                ),
              ),
              const VerticalDivider(width: 1),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
                      child: Row(children: [
                        Text(_items[_index].label, style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
                        const Spacer(),
                        _buildNotificationBell(context),
                        const SizedBox(width: 12),
                        Text(user?.name ?? '', style: TextStyle(color: theme.colorScheme.onSurfaceVariant)),
                        const SizedBox(width: 10),
                        CircleAvatar(radius: 16, child: Text((user?.name ?? 'A')[0].toUpperCase())),
                      ]),
                    ),
                    Expanded(child: page),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
