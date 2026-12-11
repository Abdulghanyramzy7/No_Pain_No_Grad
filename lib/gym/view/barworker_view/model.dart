import 'package:cloud_firestore/cloud_firestore.dart';

enum OrderStatus { newOrder, preparing, ready }

extension OrderStatusX on OrderStatus {
  String get label => switch (this) {
        OrderStatus.newOrder => 'new',
        OrderStatus.preparing => 'preparing',
        OrderStatus.ready => 'ready',
      };
  String get capitalized => '${label[0].toUpperCase()}${label.substring(1)}';
}

/// صنف واحد جوه الأوردر (نفس المفاتيح اللي placeOrder عند العميل بيكتبها).
class OrderItem {
  const OrderItem({
    required this.productId,
    required this.title,
    required this.price,
    required this.quantity,
  });

  final String productId, title;
  final double price;
  final int quantity;

  factory OrderItem.fromMap(Map<String, dynamic> m) => OrderItem(
        productId: (m['productId'] ?? '').toString(),
        title: (m['title'] ?? '').toString(),
        price: ((m['price'] ?? 0) as num).toDouble(),
        quantity: ((m['quantity'] ?? 1) as num).toInt(),
      );
}

class Order {
  const Order({
    required this.id,
    required this.userId,
    required this.name,
    required this.items,
    required this.total,
    required this.createdAt,
    this.status = OrderStatus.newOrder,
  });

  final String id, userId, name; // userId = Member ID
  final List<OrderItem> items;
  final double total;
  final DateTime createdAt;
  final OrderStatus status;

  /// بتتبني من الـ Map اللي activeOrdersStream() بترجّعه (فيه 'id' مضاف).
  factory Order.fromMap(Map<String, dynamic> m) {
    final raw = (m['items'] as List?) ?? const [];
    return Order(
      id: m['id'] as String,
      userId: (m['userId'] ?? '').toString(),
      name: (m['userName'] ?? '').toString(),
      items: [
        for (final i in raw)
          OrderItem.fromMap(Map<String, dynamic>.from(i as Map)),
      ],
      total: ((m['total'] ?? 0) as num).toDouble(),
      // createdAt بيبقى null لحظة صغيرة لحد ما السيرفر يكتب الوقت
      createdAt: (m['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      status: switch (m['status']) {
        'preparing' => OrderStatus.preparing,
        'ready' => OrderStatus.ready,
        _ => OrderStatus.newOrder, // placed
      },
    );
  }

  /// الـ ID الحقيقي طويل ومتولد عشوائي، فبنعرض أول 4 حروف بس في الشاشة.
  String get shortId => (id.length < 4 ? id : id.substring(0, 4)).toUpperCase();

  String get itemsText =>
      items.map((i) => '${i.title} ×${i.quantity}').join(', ');

  String get ago {
    final d = DateTime.now().difference(createdAt);
    if (d.inMinutes < 1) return 'now';
    if (d.inMinutes < 60) return '${d.inMinutes} min';
    if (d.inHours < 24) return '${d.inHours} h';
    return '${d.inDays} d';
  }
}

class Product {
  const Product({
    required this.id,
    required this.name,
    required this.price,
    required this.stock,
  });
  final String id, name;
  final double price;
  final int stock;
}
