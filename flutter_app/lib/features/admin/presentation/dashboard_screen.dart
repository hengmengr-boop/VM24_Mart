import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/core.dart';
import '../data/admin_cubits.dart';
import '../data/admin_service.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _selectedMonth = DateTime.now().month;
  int _selectedYear = DateTime.now().year;

  final List<MapEntry<int, String>> _months = const [
    MapEntry(1, 'January'),
    MapEntry(2, 'February'),
    MapEntry(3, 'March'),
    MapEntry(4, 'April'),
    MapEntry(5, 'May'),
    MapEntry(6, 'June'),
    MapEntry(7, 'July'),
    MapEntry(8, 'August'),
    MapEntry(9, 'September'),
    MapEntry(10, 'October'),
    MapEntry(11, 'November'),
    MapEntry(12, 'December'),
  ];

  final List<int> _years = [2024, 2025, 2026, 2027];

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (c) => StatsCubit(c.read<AdminService>())..fetch(month: _selectedMonth, year: _selectedYear),
      child: Builder(
        builder: (context) {
          final cubit = context.read<StatsCubit>();
          return Scaffold(
            body: Column(
              children: [
                // Filter Bar
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  color: Theme.of(context).colorScheme.surfaceContainerHighest.withOpacity(0.4),
                  child: Row(
                    children: [
                      const Icon(Icons.filter_list, size: 20),
                      const SizedBox(width: 8),
                      const Text('Filter:', style: TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(width: 16),
                      DropdownButton<int>(
                        value: _selectedMonth,
                        items: [
                          for (final m in _months)
                            DropdownMenuItem(value: m.key, child: Text(m.value)),
                        ],
                        onChanged: (val) {
                          if (val != null) setState(() => _selectedMonth = val);
                        },
                      ),
                      const SizedBox(width: 12),
                      DropdownButton<int>(
                        value: _selectedYear,
                        items: [
                          for (final y in _years)
                            DropdownMenuItem(value: y, child: Text('$y')),
                        ],
                        onChanged: (val) {
                          if (val != null) setState(() => _selectedYear = val);
                        },
                      ),
                      const SizedBox(width: 16),
                      FilledButton.icon(
                        onPressed: () => cubit.fetch(month: _selectedMonth, year: _selectedYear),
                        icon: const Icon(Icons.check, size: 16),
                        label: const Text('Apply'),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton(
                        onPressed: () {
                          final now = DateTime.now();
                          setState(() {
                            _selectedMonth = now.month;
                            _selectedYear = now.year;
                          });
                          cubit.fetch(month: _selectedMonth, year: _selectedYear);
                        },
                        child: const Text('Reset'),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: BlocBuilder<StatsCubit, AsyncState<DashboardStats>>(
                    builder: (context, state) => AsyncView<DashboardStats>(
                      state: state,
                      onRetry: () => cubit.fetch(month: _selectedMonth, year: _selectedYear),
                      builder: (stats) => RefreshIndicator(
                        onRefresh: () => cubit.fetch(month: _selectedMonth, year: _selectedYear, silent: true),
                        child: _Body(stats: stats),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.stats});
  final DashboardStats stats;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // 4 Stat Cards matching ShopMaster
        LayoutBuilder(builder: (context, box) {
          final cols = box.maxWidth >= 1000 ? 4 : (box.maxWidth >= 520 ? 2 : 1);
          final w = (box.maxWidth - 16 * (cols - 1)) / cols;
          return Wrap(spacing: 16, runSpacing: 16, children: [
            _StatCard(width: w, icon: Icons.attach_money, color: Colors.green, label: 'Total Revenue', value: money(stats.revenue), trend: '↑ ${stats.growth}% from last month', trendUp: true),
            _StatCard(width: w, icon: Icons.receipt_long, color: Colors.blue, label: 'Total Orders', value: '${stats.totalOrders}', trend: '↑ 8.2% from last month', trendUp: true),
            _StatCard(width: w, icon: Icons.people_alt_outlined, color: Colors.orange, label: 'Total Customers', value: '${stats.totalCustomers}', trend: '↑ 5.1% from last month', trendUp: true),
            _StatCard(width: w, icon: Icons.inventory_2_outlined, color: Colors.purple, label: 'Products', value: '${stats.totalProducts}', trend: 'Active inventory', trendUp: true),
          ]);
        }),
        const SizedBox(height: 16),
        // Sales Overview & Order Status Summary
        LayoutBuilder(builder: (context, box) {
          final wide = box.maxWidth >= 900;
          final chart = _SalesChart(stats: stats);
          final status = _StatusBreakdown(counts: stats.ordersByStatus, total: stats.totalOrders);
          return wide
              ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(flex: 2, child: chart),
                  const SizedBox(width: 16),
                  Expanded(child: status),
                ])
              : Column(children: [chart, const SizedBox(height: 16), status]);
        }),
        const SizedBox(height: 16),
        // Top Selling Products & Recent Orders
        LayoutBuilder(builder: (context, box) {
          final wide = box.maxWidth >= 900;
          final topProducts = _TopProducts(items: stats.topProducts);
          final recent = _RecentOrders(orders: stats.recentOrders);
          return wide
              ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: topProducts),
                  const SizedBox(width: 16),
                  Expanded(flex: 2, child: recent),
                ])
              : Column(children: [topProducts, const SizedBox(height: 16), recent]);
        }),
        const SizedBox(height: 16),
        // Low Stock Alerts
        _LowStock(items: stats.lowStock),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.width, required this.icon, required this.color, required this.label, required this.value, required this.trend, required this.trendUp});
  final double width;
  final IconData icon;
  final Color color;
  final String label;
  final String value;
  final String trend;
  final bool trendUp;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: width,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                CircleAvatar(radius: 20, backgroundColor: color.withOpacity(0.12), child: Icon(icon, color: color, size: 20)),
                const Spacer(),
                Icon(trendUp ? Icons.trending_up : Icons.trending_down, size: 18, color: trendUp ? Colors.green : Colors.red),
              ]),
              const SizedBox(height: 12),
              Text(label, style: TextStyle(color: theme.colorScheme.onSurfaceVariant, fontSize: 13)),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(value, style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 6),
              Text(trend, style: TextStyle(color: trendUp ? Colors.green.shade700 : Colors.red.shade700, fontSize: 11, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }
}

class _SalesChart extends StatelessWidget {
  const _SalesChart({required this.stats});
  final DashboardStats stats;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final points = stats.sales;
    final maxRev = points.fold<double>(0, (m, p) => p.revenue > m ? p.revenue : m);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Sales Overview', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 2),
                    Text('Sales performance for ${stats.month}/${stats.year}', style: TextStyle(color: theme.colorScheme.onSurfaceVariant, fontSize: 12)),
                  ],
                ),
                const Spacer(),
                OutlinedButton.icon(
                  onPressed: () {},
                  icon: const Text('Monthly'),
                  label: const Icon(Icons.arrow_drop_down, size: 16),
                ),
              ],
            ),
            const SizedBox(height: 20),
            if (points.isEmpty)
              const SizedBox(height: 200, child: Center(child: Text('No sales data for this month')))
            else
              SizedBox(
                height: 200,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (final p in points)
                        Tooltip(
                          message: '${p.date}\nSales: ${money(p.revenue)}\nOrders: ${p.orders}',
                          child: Container(
                            width: 32,
                            margin: const EdgeInsets.symmetric(horizontal: 2),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Text(p.revenue > 0 ? '\$${p.revenue.toStringAsFixed(0)}' : '', style: const TextStyle(fontSize: 9)),
                                const SizedBox(height: 4),
                                Container(
                                  height: maxRev > 0 ? (140 * p.revenue / maxRev).clamp(4.0, 140.0) : 4.0,
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.primary,
                                    borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text('${p.day ?? p.date.substring(8)}', style: const TextStyle(fontSize: 10, color: Colors.grey)),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 16),
            const Divider(height: 1),
            const SizedBox(height: 16),
            // Bottom summary stats matching ShopMaster (Total Sales, Avg Daily Sales, Growth)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Total Sales', style: TextStyle(color: Colors.grey, fontSize: 12)),
                    const SizedBox(height: 2),
                    Text(money(stats.revenue), style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Avg Daily Sales', style: TextStyle(color: Colors.grey, fontSize: 12)),
                    const SizedBox(height: 2),
                    Text(money(stats.avgDailySales), style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Growth', style: TextStyle(color: Colors.grey, fontSize: 12)),
                    const SizedBox(height: 2),
                    Text('${stats.growth}%', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, color: Colors.green)),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusBreakdown extends StatelessWidget {
  const _StatusBreakdown({required this.counts, required this.total});
  final Map<String, int> counts;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Order Status Summary', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            for (final s in orderStatuses)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: StatusChip.colorOf(s)),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(width: 80, child: Text(capitalize(s), style: const TextStyle(fontWeight: FontWeight.w500))),
                  Expanded(
                    child: LinearProgressIndicator(
                      value: total > 0 ? (counts[s] ?? 0) / total : 0,
                      minHeight: 8,
                      color: StatusChip.colorOf(s),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(width: 36, child: Text('${counts[s] ?? 0}', textAlign: TextAlign.end, style: const TextStyle(fontWeight: FontWeight.bold))),
                ]),
              ),
          ],
        ),
      ),
    );
  }
}

class _TopProducts extends StatelessWidget {
  const _TopProducts({required this.items});
  final List<TopProductItem> items;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final maxSold = items.fold<int>(1, (m, i) => i.totalSold > m ? i.totalSold : m);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('Top Selling Products', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                const Spacer(),
                TextButton(onPressed: () {}, child: const Text('View All')),
              ],
            ),
            const SizedBox(height: 12),
            if (items.isEmpty)
              const Padding(padding: EdgeInsets.symmetric(vertical: 24), child: Center(child: Text('No product sales yet')))
            else
              for (final i in items)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      ClipRRect(borderRadius: BorderRadius.circular(8), child: AppImage(url: i.image, width: 44, height: 44)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(i.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold)),
                            const SizedBox(height: 4),
                            LinearProgressIndicator(
                              value: maxSold > 0 ? i.totalSold / maxSold : 0,
                              minHeight: 6,
                              color: theme.colorScheme.primary,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text('${i.totalSold} Sold', style: TextStyle(color: theme.colorScheme.onSurfaceVariant, fontWeight: FontWeight.w600, fontSize: 12)),
                    ],
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class _RecentOrders extends StatelessWidget {
  const _RecentOrders({required this.orders});
  final List<Order> orders;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('Recent orders', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                const Spacer(),
                SizedBox(
                  width: 140,
                  height: 36,
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: 'Search',
                      prefixIcon: const Icon(Icons.search, size: 16),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
                      filled: true,
                      fillColor: theme.colorScheme.surfaceContainerHighest,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (orders.isEmpty)
              const Padding(padding: EdgeInsets.symmetric(vertical: 24), child: Center(child: Text('No orders yet')))
            else
              Table(
                columnWidths: const {
                  0: FlexColumnWidth(2),
                  1: FlexColumnWidth(2),
                  2: FlexColumnWidth(2),
                  3: FlexColumnWidth(1.5),
                  4: FlexColumnWidth(1.5),
                },
                children: [
                  TableRow(
                    decoration: BoxDecoration(border: Border(bottom: BorderSide(color: theme.dividerColor))),
                    children: [
                      Padding(padding: const EdgeInsets.all(8), child: Text('Order ID', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.grey))),
                      Padding(padding: const EdgeInsets.all(8), child: Text('Customer', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.grey))),
                      Padding(padding: const EdgeInsets.all(8), child: Text('Date', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.grey))),
                      Padding(padding: const EdgeInsets.all(8), child: Text('Amount', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.grey))),
                      Padding(padding: const EdgeInsets.all(8), child: Text('Payment', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.grey))),
                    ],
                  ),
                  ...orders.map((o) => TableRow(
                        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: theme.dividerColor.withOpacity(0.5)))),
                        children: [
                          Padding(padding: const EdgeInsets.all(10), child: Text(o.orderNumber, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13))),
                          Padding(padding: const EdgeInsets.all(10), child: Text(o.customerName ?? 'Customer', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13))),
                          Padding(padding: const EdgeInsets.all(10), child: Text(shortDate(o.createdAt), style: const TextStyle(fontSize: 12, color: Colors.grey))),
                          Padding(padding: const EdgeInsets.all(10), child: Text(money(o.totalPrice), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13))),
                          Padding(
                            padding: const EdgeInsets.all(10),
                            child: Text(
                              o.isPaid ? 'Paid' : 'Pending',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                                color: o.isPaid ? Colors.green : Colors.orange,
                              ),
                            ),
                          ),
                        ],
                      )),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _LowStock extends StatelessWidget {
  const _LowStock({required this.items});
  final List<LowStockItem> items;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(Icons.warning_amber_rounded, color: Colors.orange.shade800),
              const SizedBox(width: 8),
              Text('Low stock alerts', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            ]),
            const SizedBox(height: 8),
            if (items.isEmpty)
              const Padding(padding: EdgeInsets.symmetric(vertical: 16), child: Text('All products are well stocked 🎉'))
            else
              for (final i in items)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: ClipRRect(borderRadius: BorderRadius.circular(8), child: AppImage(url: i.image, width: 40, height: 40)),
                  title: Text(i.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                  trailing: Text(i.totalStock == 0 ? 'Out of stock' : '${i.totalStock} left',
                      style: TextStyle(color: theme.colorScheme.error, fontWeight: FontWeight.w600)),
                ),
          ],
        ),
      ),
    );
  }
}
