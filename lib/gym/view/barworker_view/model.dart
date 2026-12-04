enum OrderStatus { newOrder, preparing, ready }

extension OrderStatusX on OrderStatus {
  String get label => switch (this) {
        OrderStatus.newOrder => 'new',
        OrderStatus.preparing => 'preparing',
        OrderStatus.ready => 'ready',
      };
  String get capitalized => '${label[0].toUpperCase()}${label.substring(1)}';
}

class Order {
  const Order({
    required this.id,
    required this.name,
    required this.items,
    required this.total,
    required this.ago,
    this.status = OrderStatus.newOrder,
  });

  final int id, total;
  final String name, items, ago;
  final OrderStatus status;

  Order copyWith({OrderStatus? status}) => Order(
        id: id,
        name: name,
        items: items,
        total: total,
        ago: ago,
        status: status ?? this.status,
      );
}

class Product {
  const Product(this.name, this.sub, this.price);
  final String name, sub;
  final int price;

  Product copyWith({int? price}) => Product(name, sub, price ?? this.price);
}
