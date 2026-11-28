import 'json_utils.dart';
import 'order.dart';

class SalesPoint {
  const SalesPoint({
    required this.date,
    required this.revenue,
    required this.orders,
    this.day,
  });

  final String date;
  final double revenue;
  final int orders;
  final int? day;
}

class LowStockItem {
  const LowStockItem({
    required this.id,
    required this.name,
    required this.totalStock,
    this.image,
  });

  final String id;
  final String name;
  final int totalStock;
  final String? image;
}

class TopProductItem {
  const TopProductItem({
    required this.id,
    required this.name,
    required this.totalSold,
    this.image,
  });

  final String id;
  final String name;
  final int totalSold;
  final String? image;

  factory TopProductItem.fromJson(Map<String, dynamic> j) => TopProductItem(
        id: (j['_id'] ?? '') as String,
        name: (j['name'] ?? '') as String,
        totalSold: toI(j['totalSold']),
        image: j['image'] as String?,
      );
}

class BestSellerItem {
  const BestSellerItem({
    required this.id,
    required this.name,
    required this.totalQuantity,
    required this.totalRevenue,
  });

  final String id;
  final String name;
  final int totalQuantity;
  final double totalRevenue;

  factory BestSellerItem.fromJson(Map<String, dynamic> j) => BestSellerItem(
        id: (j['_id'] ?? '') as String,
        name: (j['name'] ?? 'Product') as String,
        totalQuantity: toI(j['totalQuantity']),
        totalRevenue: toD(j['totalRevenue']),
      );
}

class DashboardStats {
  const DashboardStats({
    required this.month,
    required this.year,
    required this.revenue,
    required this.totalOrders,
    required this.totalCustomers,
    required this.totalProducts,
    required this.avgDailySales,
    required this.growth,
    required this.ordersByStatus,
    required this.sales,
    required this.lowStock,
    required this.recentOrders,
    required this.topProducts,
  });

  final int month;
  final int year;
  final double revenue;
  final int totalOrders;
  final int totalCustomers;
  final int totalProducts;
  final double avgDailySales;
  final double growth;
  final Map<String, int> ordersByStatus;
  final List<SalesPoint> sales;
  final List<LowStockItem> lowStock;
  final List<Order> recentOrders;
  final List<TopProductItem> topProducts;

  factory DashboardStats.fromJson(Map<String, dynamic> j) {
    final byStatus = asMap(j['ordersByStatus']).map((k, v) => MapEntry(k, toI(v)));
    final rawSales = (j['salesForMonth'] is List && (j['salesForMonth'] as List).isNotEmpty)
        ? asMapList(j['salesForMonth'])
        : asMapList(j['salesLast7Days']);

    return DashboardStats(
      month: toI(j['month']) > 0 ? toI(j['month']) : DateTime.now().month,
      year: toI(j['year']) > 0 ? toI(j['year']) : DateTime.now().year,
      revenue: toD(j['revenue']),
      totalOrders: toI(j['totalOrders']),
      totalCustomers: toI(j['totalCustomers']),
      totalProducts: toI(j['totalProducts']),
      avgDailySales: toD(j['avgDailySales']),
      growth: toD(j['growth']),
      ordersByStatus: byStatus,
      sales: rawSales
          .map((e) => SalesPoint(
                date: (e['date'] ?? '') as String,
                revenue: toD(e['revenue']),
                orders: toI(e['orders']),
                day: e['day'] != null ? toI(e['day']) : null,
              ))
          .toList(),
      lowStock: asMapList(j['lowStock']).map((e) {
        final imgs = e['images'] is List && (e['images'] as List).isNotEmpty
            ? asMap((e['images'] as List).first)['url'] as String?
            : null;
        return LowStockItem(
          id: (e['_id'] ?? '') as String,
          name: (e['name'] ?? '') as String,
          totalStock: toI(e['totalStock']),
          image: imgs,
        );
      }).toList(),
      recentOrders: asMapList(j['recentOrders']).map(Order.fromJson).toList(),
      topProducts: asMapList(j['topProducts']).map(TopProductItem.fromJson).toList(),
    );
  }
}

class ReportSummary {
  const ReportSummary({
    required this.totalOrders,
    required this.totalRevenue,
    required this.avgOrderValue,
  });

  final int totalOrders;
  final double totalRevenue;
  final double avgOrderValue;

  factory ReportSummary.fromJson(Map<String, dynamic> j) => ReportSummary(
        totalOrders: toI(j['totalOrders']),
        totalRevenue: toD(j['totalRevenue']),
        avgOrderValue: toD(j['avgOrderValue']),
      );
}

class ReportData {
  const ReportData({
    required this.startDate,
    required this.endDate,
    required this.summary,
    required this.dailySales,
    required this.bestSellers,
    required this.ordersByStatus,
  });

  final String startDate;
  final String endDate;
  final ReportSummary summary;
  final List<SalesPoint> dailySales;
  final List<BestSellerItem> bestSellers;
  final Map<String, int> ordersByStatus;

  factory ReportData.fromJson(Map<String, dynamic> j) => ReportData(
        startDate: (j['startDate'] ?? '') as String,
        endDate: (j['endDate'] ?? '') as String,
        summary: ReportSummary.fromJson(asMap(j['summary'])),
        dailySales: asMapList(j['dailySales'])
            .map((e) => SalesPoint(
                  date: (e['_id'] ?? e['date'] ?? '') as String,
                  revenue: toD(e['revenue']),
                  orders: toI(e['orders']),
                ))
            .toList(),
        bestSellers: asMapList(j['bestSellers']).map(BestSellerItem.fromJson).toList(),
        ordersByStatus: asMap(j['ordersByStatus']).map((k, v) => MapEntry(k, toI(v))),
      );
}

class AdminUser {
  const AdminUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.isActive,
    required this.orderCount,
    required this.totalSpent,
    this.createdAt,
  });

  final String id;
  final String name;
  final String email;
  final String role;
  final bool isActive;
  final int orderCount;
  final double totalSpent;
  final DateTime? createdAt;

  factory AdminUser.fromJson(Map<String, dynamic> j) => AdminUser(
        id: j['_id'] as String,
        name: (j['name'] ?? '') as String,
        email: (j['email'] ?? '') as String,
        role: (j['role'] ?? 'customer') as String,
        isActive: j['isActive'] != false,
        orderCount: toI(j['orderCount']),
        totalSpent: toD(j['totalSpent']),
        createdAt: toDate(j['createdAt']),
      );
}
