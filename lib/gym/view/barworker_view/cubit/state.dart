







import '../models.dart';

class GymState {
  const GymState({
    required this.orders,
    required this.products,
    this.tab = OrderStatus.newOrder,
    this.byMember = false,
  });

  final List<Order> orders;
  final List<Product> products;
  final OrderStatus tab; // selected tab in "All orders"
  final bool byMember; // All orders / By member

  List<Order> get visibleOrders => orders.where((o) => o.status == tab).toList();
  int count(OrderStatus s) => orders.where((o) => o.status == s).length;

  GymState copyWith({
    List<Order>? orders,
    List<Product>? products,
    OrderStatus? tab,
    bool? byMember,
  }) =>
      GymState(
        orders: orders ?? this.orders,
        products: products ?? this.products,
        tab: tab ?? this.tab,
        byMember: byMember ?? this.byMember,
      );
}












// part of 'gym_cubit.dart';

// @immutable
// sealed class GymState {}

// final class GymInitial extends GymState {}
