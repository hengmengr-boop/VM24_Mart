import 'package:equatable/equatable.dart';
import 'json_utils.dart';

const orderStatuses = ['pending', 'processing', 'shipped', 'delivered', 'cancelled'];

/// Same rules as the backend.
const orderTransitions = <String, List<String>>{
  'pending': ['processing', 'cancelled'],
  'processing': ['shipped', 'cancelled'],
  'shipped': ['delivered'],
  'delivered': [],
  'cancelled': [],
};

class Address extends Equatable {
  const Address({
    this.id,
    required this.fullName,
    required this.phone,
    required this.line1,
    this.line2,
    required this.city,
    this.state,
    required this.postalCode,
    required this.country,
    this.isDefault = false,
  });

  final String? id;
  final String fullName;
  final String phone;
  final String line1;
  final String? line2;
  final String city;
  final String? state;
  final String postalCode;
  final String country;
  final bool isDefault;

  String get oneLine => [line1, line2, city, state, postalCode, country]
      .whereType<String>()
      .where((s) => s.isNotEmpty)
      .join(', ');

  factory Address.fromJson(Map<String, dynamic> j) => Address(
        id: j['_id'] as String?,
        fullName: (j['fullName'] ?? '') as String,
        phone: (j['phone'] ?? '') as String,
        line1: (j['line1'] ?? '') as String,
        line2: j['line2'] as String?,
        city: (j['city'] ?? '') as String,
        state: j['state'] as String?,
        postalCode: (j['postalCode'] ?? '') as String,
        country: (j['country'] ?? '') as String,
        isDefault: j['isDefault'] == true,
      );

  Map<String, dynamic> toJson() => {
        'fullName': fullName,
        'phone': phone,
        'line1': line1,
        if (line2 != null && line2!.isNotEmpty) 'line2': line2,
        'city': city,
        if (state != null && state!.isNotEmpty) 'state': state,
        'postalCode': postalCode,
        'country': country,
        'isDefault': isDefault,
      };

  @override
  List<Object?> get props => [id, fullName, phone, line1, line2, city, state, postalCode, country, isDefault];
}

class OrderItem {
  const OrderItem({
    required this.name,
    required this.price,
    required this.quantity,
    this.image,
    this.variantLabel,
  });
  final String name;
  final String? image;
  final double price;
  final int quantity;
  final String? variantLabel;

  double get lineTotal => price * quantity;

  factory OrderItem.fromJson(Map<String, dynamic> j) {
    final v = asMap(j['variant']);
    final label = [v['color'], v['size']].whereType<String>().where((s) => s.isNotEmpty).join(' / ');
    return OrderItem(
      name: (j['name'] ?? '') as String,
      image: j['image'] as String?,
      price: toD(j['price']),
      quantity: toI(j['quantity']),
      variantLabel: label.isEmpty ? null : label,
    );
  }
}

class StatusEvent {
  const StatusEvent({required this.status, this.note, this.at});
  final String status;
  final String? note;
  final DateTime? at;

  factory StatusEvent.fromJson(Map<String, dynamic> j) =>
      StatusEvent(status: (j['status'] ?? '') as String, note: j['note'] as String?, at: toDate(j['at']));
}

class Order {
  const Order({
    required this.id,
    required this.orderNumber,
    required this.items,
    required this.shippingAddress,
    required this.paymentMethod,
    required this.itemsPrice,
    required this.shippingPrice,
    required this.taxPrice,
    required this.totalPrice,
    required this.isPaid,
    required this.status,
    required this.history,
    this.trackingNumber,
    this.createdAt,
    this.deliveredAt,
    this.customerName,
    this.customerEmail,
  });

  final String id;
  final String orderNumber;
  final List<OrderItem> items;
  final Address shippingAddress;
  final String paymentMethod;
  final double itemsPrice;
  final double shippingPrice;
  final double taxPrice;
  final double totalPrice;
  final bool isPaid;
  final String status;
  final List<StatusEvent> history;
  final String? trackingNumber;
  final DateTime? createdAt;
  final DateTime? deliveredAt;
  final String? customerName;
  final String? customerEmail;

  int get itemCount => items.fold(0, (a, i) => a + i.quantity);
  bool get canCustomerCancel => status == 'pending' && !isPaid;

  DateTime? timeOf(String s) {
    for (final e in history.reversed) {
      if (e.status == s) return e.at;
    }
    return null;
  }

  factory Order.fromJson(Map<String, dynamic> j) {
    final user = j['user'];
    return Order(
      id: j['_id'] as String,
      orderNumber: (j['orderNumber'] ?? '') as String,
      items: asMapList(j['items']).map(OrderItem.fromJson).toList(),
      shippingAddress: Address.fromJson(asMap(j['shippingAddress'])),
      paymentMethod: (j['paymentMethod'] ?? 'cod') as String,
      itemsPrice: toD(j['itemsPrice']),
      shippingPrice: toD(j['shippingPrice']),
      taxPrice: toD(j['taxPrice']),
      totalPrice: toD(j['totalPrice']),
      isPaid: j['isPaid'] == true,
      status: (j['status'] ?? 'pending') as String,
      history: asMapList(j['statusHistory']).map(StatusEvent.fromJson).toList(),
      trackingNumber: j['trackingNumber'] as String?,
      createdAt: toDate(j['createdAt']),
      deliveredAt: toDate(j['deliveredAt']),
      customerName: user is Map ? user['name'] as String? : null,
      customerEmail: user is Map ? user['email'] as String? : null,
    );
  }
}
