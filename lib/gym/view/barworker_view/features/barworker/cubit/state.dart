import 'package:no_pain_no_grad/gym/view/barworker_view/features/barworker/models/model.dart';

class GymState {
  const GymState({
    required this.orders,
    required this.products,
    this.tab = OrderStatus.newOrder,
    this.byMember = false,
    this.loading = true,
    this.inside = 0,
    this.capacity = 100,
    this.errorMessage,
  });

  final List<Order> orders;
  final List<Product> products;
  final OrderStatus tab; // selected tab in "All orders"
  final bool byMember; // All orders / By member
  final bool loading; // لسه مستنيين أول رد من Firestore
  final int inside; // عدد اللي جوه الجيم (Live floor)
  final int capacity; // السعة القصوى
  final String? errorMessage;

  List<Order> get visibleOrders =>
      orders.where((o) => o.status == tab).toList();
  int count(OrderStatus s) => orders.where((o) => o.status == s).length;

  GymState copyWith({
    List<Order>? orders,
    List<Product>? products,
    OrderStatus? tab,
    bool? byMember,
    bool? loading,
    int? inside,
    int? capacity,
    String? errorMessage,
    bool clearErrorMessage = false,
  }) =>
      GymState(
        orders: orders ?? this.orders,
        products: products ?? this.products,
        tab: tab ?? this.tab,
        byMember: byMember ?? this.byMember,
        loading: loading ?? this.loading,
        inside: inside ?? this.inside,
        capacity: capacity ?? this.capacity,
        errorMessage:
            clearErrorMessage ? null : errorMessage ?? this.errorMessage,
      );
}
