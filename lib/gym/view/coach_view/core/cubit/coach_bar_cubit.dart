import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../customer_view/features/gym_bar/model/items_model.dart';
import '../../../customer_view/features/log_in/hive_helper/auth_hive_helper.dart';
import '../../../../core/services/firestore_service.dart';

class CoachBarCartState {
  const CoachBarCartState({
    this.quantities = const {},
    this.category = '',
    this.isPlacingOrder = false,
    this.lastOrderId,
  });

  final Map<String, int> quantities;
  final String category;
  final bool isPlacingOrder;
  final String? lastOrderId;

  int get itemCount => quantities.values.fold(0, (sum, count) => sum + count);

  CoachBarCartState copyWith({
    Map<String, int>? quantities,
    String? category,
    bool? isPlacingOrder,
    String? lastOrderId,
    bool clearLastOrderId = false,
  }) =>
      CoachBarCartState(
        quantities: quantities ?? this.quantities,
        category: category ?? this.category,
        isPlacingOrder: isPlacingOrder ?? this.isPlacingOrder,
        lastOrderId:
            clearLastOrderId ? null : (lastOrderId ?? this.lastOrderId),
      );
}

class CoachBarCubit extends Cubit<CoachBarCartState> {
  CoachBarCubit() : super(const CoachBarCartState());

  void selectCategory(String category) =>
      emit(state.copyWith(category: category));

  void changeQuantity(ProductModel product, int delta) {
    final updated = Map<String, int>.from(state.quantities);
    final quantity = (updated[product.id] ?? 0) + delta;
    if (quantity <= 0) {
      updated.remove(product.id);
    } else {
      updated[product.id] = quantity;
    }
    emit(state.copyWith(quantities: updated));
  }

  Future<String?> placeOrder(List<ProductModel> products) async {
    if (state.isPlacingOrder || state.itemCount == 0) return null;
    emit(state.copyWith(isPlacingOrder: true));
    try {
      final items = products
          .where((product) => (state.quantities[product.id] ?? 0) > 0)
          .map((product) => {
                'productId': product.id,
                'title': product.productTitle,
                'price': product.price,
                'quantity': state.quantities[product.id],
              })
          .toList();
      final userId = AuthHiveHelper.memberId;
      final profile = await FirestoreService().getUserById(userId);
      final orderId = await FirestoreService().createOrder(
        userId: userId,
        userName: (profile?['name'] ?? userId).toString(),
        items: items,
        total: products.fold<double>(
          0,
          (total, product) =>
              total + product.price * (state.quantities[product.id] ?? 0),
        ),
      );
      emit(state.copyWith(
        quantities: const {},
        isPlacingOrder: false,
        lastOrderId: orderId,
      ));
      return orderId;
    } catch (_) {
      emit(state.copyWith(isPlacingOrder: false));
      rethrow;
    }
  }
}

class CoachOrdersState {
  const CoachOrdersState({
    this.orders = const [],
    this.isLoading = true,
    this.hasError = false,
  });

  final List<Map<String, dynamic>> orders;
  final bool isLoading;
  final bool hasError;
}

class CoachOrdersCubit extends Cubit<CoachOrdersState> {
  CoachOrdersCubit(String userId) : super(const CoachOrdersState()) {
    _subscription = FirestoreService()
        .ordersStreamForUser(userId)
        .listen(
          (orders) => emit(CoachOrdersState(orders: orders, isLoading: false)),
          onError: (_) => emit(const CoachOrdersState(
            isLoading: false,
            hasError: true,
          )),
        );
  }

  late final StreamSubscription<List<Map<String, dynamic>>> _subscription;

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
