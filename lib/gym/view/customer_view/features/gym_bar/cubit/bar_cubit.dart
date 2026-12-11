import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:no_pain_no_grad/gym/core/services/firestore_service.dart';
import 'package:no_pain_no_grad/gym/view/customer_view/features/gym_bar/hive_helper/bar_hive_helper.dart';
import 'package:no_pain_no_grad/gym/view/customer_view/features/gym_bar/model/items_model.dart';
import 'package:no_pain_no_grad/gym/view/customer_view/features/log_in/hive_helper/auth_hive_helper.dart';
part './bar_state.dart';

class BarCubit extends Cubit<BarState> {
  BarCubit() : super(BarInitial());

  Future<void> getBar() async {
    emit(BarLoadingState());
    await BarHiveHelper.getBar();
    emit(BarSuccessState());
  }

  void changeCategory(String category) {
    BarHiveHelper.selectedCategory = category;
    emit(BarCategoryChangedState());
  }

  Future<void> addProduct(ProductModel product) async {
    await BarHiveHelper.addToCart(product);
    emit(BarProductAddedState());
  }

  Future<void> clearCart() async {
    await BarHiveHelper.clearCart();
    emit(BarCartClearedState());
  }

  String? currentOrderId;

  Future<void> placeOrder() async {
    final userId = AuthHiveHelper.memberId;
    final userData = await FirestoreService().getUserById(userId);
    final userName = userData?['name'] ?? '';

    final items = BarHiveHelper.cartItems
        .map((c) => {
              'productId': c.product.id,
              'title': c.effectiveProduct.productTitle,
              'price': c.effectiveProduct.price,
              'quantity': c.quantity,
            })
        .toList();
    final total = BarHiveHelper.cartItems.fold<double>(0, (s, c) => s + c.total);

    currentOrderId = await FirestoreService().createOrder(
      userId: userId,
      userName: userName,
      items: items,
      total: total,
    );
    await BarHiveHelper.placeOrder();
    emit(BarOrderPlacedState());
  }

  Future<void> cancelOrder() async {
    if (currentOrderId != null) {
      await FirestoreService().updateOrderStatus(currentOrderId!, 'cancelled');
    }
    await BarHiveHelper.cancelOrder();
    emit(BarOrderCancelledState());
  }
}
