import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:no_pain_no_grad/gym/core/services/firestore_service.dart';
import 'package:no_pain_no_grad/gym/view/barworker_view/features/barworker/models/model.dart';
import 'package:no_pain_no_grad/gym/view/barworker_view/features/barworker/cubit/state.dart';
import 'package:no_pain_no_grad/gym/view/customer_view/features/log_in/hive_helper/auth_hive_helper.dart';

class GymCubit extends Cubit<GymState> {
  GymCubit({FirestoreService? service})
      : _service = service ?? FirestoreService(),
        super(const GymState(orders: [], products: [])) {
    // الأوردرات النشطة لحظيًا
    _ordersSub = _service.activeOrdersStream().listen(
          (list) => emit(state.copyWith(
            orders: list.map(Order.fromMap).toList(),
            loading: false,
            clearErrorMessage: true,
          )),
          onError: (error) => emit(state.copyWith(
            loading: false,
            errorMessage: 'Unable to load bar orders: $error',
          )),
        );
    // عدد اللي جوه الجيم (Live floor + Crowd)
    _insideSub = _service.insideCountStream().listen(
          (n) => emit(state.copyWith(inside: n, clearErrorMessage: true)),
          onError: (error) => emit(state.copyWith(
            errorMessage: 'Unable to load gym occupancy: $error',
          )),
        );
    // المنتجات لحظيًا (Stock + Prices)
    _productsSub = _service.productsStream().listen(
          (list) => emit(state.copyWith(
            products: [
              for (final p in list)
                Product(
                  id: p.id,
                  name: p.productTitle,
                  price: p.price,
                  stock: p.stockQuantity,
                ),
            ],
            clearErrorMessage: true,
          )),
          onError: (error) => emit(state.copyWith(
            errorMessage: 'Unable to load bar products: $error',
          )),
        );
    _loadCapacity();
  }

  final FirestoreService _service;
  StreamSubscription? _ordersSub, _insideSub, _productsSub;

  /// بيدور في settings/occupancy على أي field رقم اسمه فيه cap أو max أو limit.
  /// لو ملقاش، السعة بتفضل 100.
  Future<void> _loadCapacity() async {
    try {
      final occ = await _service.getOccupancy();
      num? cap;
      if (occ != null) {
        for (final e in occ.entries) {
          final k = e.key.toLowerCase();
          if (e.value is num &&
              (k.contains('cap') || k.contains('max') || k.contains('limit'))) {
            cap = e.value as num;
            break;
          }
        }
      }
      if (!isClosed && cap != null && cap > 0) {
        emit(state.copyWith(capacity: cap.toInt()));
      }
    } catch (error) {
      if (!isClosed) {
        emit(state.copyWith(
          errorMessage: 'Unable to load gym capacity: $error',
        ));
      }
    }
  }

  // ---------- UI state ----------
  void setByMember(bool value) => emit(state.copyWith(byMember: value));
  void setTab(OrderStatus tab) => emit(state.copyWith(tab: tab));

  // ---------- Orders (Firestore) ----------

  Future<List<Map<String, dynamic>>> stockCheck(String id) =>
      _service.stockCheckForOrder(id);

  Future<void> acceptOrder(String id, int prepMinutes) =>
      _service.acceptOrderAndDeductStock(id, prepMinutes: prepMinutes);

  Future<void> markReady(String id) async {
    await _service.updateOrderStatus(id, 'ready');
    emit(state.copyWith(tab: OrderStatus.ready));
  }

  Future<void> rejectOrder(String id, String reason) =>
      _service.rejectOrderWithReason(id, reason);

  Future<void> confirmHandover(String id) =>
      _service.confirmHandoverByStaff(id);

  // ---------- Prices (Firestore) ----------

  /// بيحفظ السعر الجديد في products ومعاه سجل في price_history
  /// باسم العامل اللي عدّل.
  Future<void> setPrice(Product p, double newPrice) async {
    final user = await _service.getUserById(AuthHiveHelper.memberId);
    final editor = (user?['name'] ?? 'Bar worker').toString();
    await _service.updateProductPrice(
      productId: p.id,
      productTitle: p.name,
      oldPrice: p.price,
      newPrice: newPrice,
      editedBy: editor,
      editorRole: 'barWorker',
    );
  }

  // ---------- Crowd ----------

  /// الرسم بالساعة في شاشة Crowd
  Future<Map<int, int>> hourlyToday() =>
      _service.todayHourlyOccupancy();

  @override
  Future<void> close() {
    _ordersSub?.cancel();
    _insideSub?.cancel();
    _productsSub?.cancel();
    return super.close();
  }
}
