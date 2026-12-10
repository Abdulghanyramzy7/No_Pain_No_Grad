import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:no_pain_no_grad/gym/core/services/firestore_service.dart';
import 'package:no_pain_no_grad/gym/view/barworker_view/model.dart';
import 'package:no_pain_no_grad/gym/view/barworker_view/cubit/state.dart';

class GymCubit extends Cubit<GymState> {
  GymCubit({FirestoreService? service})
      : _service = service ?? FirestoreService(),
        super(const GymState(
          orders: [],
          // الأسعار لسه محلية (شاشة Prices مش من الأربع شاشات دول)
          products: [
            Product('Protein Shake', 'Chocolate · 30 g protein', 70),
            Product('Banana Oat Shake', 'Peanut butter', 60),
            Product('Chicken Meal', 'Rice & vegetables', 120),
            Product('Protein Bar', '', 50),
          ],
        )) {
    // الأوردرات النشطة لحظيًا: أي تغيير في Firestore بيوصل الشاشة لوحده
    _ordersSub = _service.activeOrdersStream().listen(
      (list) => emit(state.copyWith(
        orders: list.map(Order.fromMap).toList(),
        loading: false,
      )),
      onError: (_) => emit(state.copyWith(loading: false)),
    );
    // عدد اللي جوه الجيم (Live floor)
    _insideSub = _service
        .insideCountStream()
        .listen((n) => emit(state.copyWith(inside: n)));
    _loadCapacity();
  }

  final FirestoreService _service;
  StreamSubscription? _ordersSub, _insideSub;

  // TODO: تأكدي من اسم الـ key الحقيقي للسعة في settings/occupancy
  // (الدليل بيقول أسماؤها في GymOccupancy). لو مش لاقي، السعة بتفضل 100.
  Future<void> _loadCapacity() async {
    try {
      final occ = await _service.getOccupancy();
      final cap = (occ?['capacity'] ?? occ?['maxCapacity'] ?? occ?['max']) as num?;
      if (!isClosed && cap != null && cap > 0) {
        emit(state.copyWith(capacity: cap.toInt()));
      }
    } catch (_) {}
  }

  // ---------- UI state ----------
  void setByMember(bool value) => emit(state.copyWith(byMember: value));
  void setTab(OrderStatus tab) => emit(state.copyWith(tab: tab));

  // ---------- Orders (Firestore) ----------

  /// Stock check لشاشة Review.
  Future<List<Map<String, dynamic>>> stockCheck(String id) =>
      _service.stockCheckForOrder(id);

  /// Accept: بيخصم المخزون ويحوّل الأوردر لـ preparing ويحفظ وقت التحضير
  /// (بيرمي Exception لو المخزون مش كفاية).
  Future<void> acceptOrder(String id, int prepMinutes) =>
      _service.acceptOrderAndDeductStock(id, prepMinutes: prepMinutes);

  /// Mark ready
  Future<void> markReady(String id) async {
    await _service.updateOrderStatus(id, 'ready');
    emit(state.copyWith(tab: OrderStatus.ready));
  }

  /// Reject: الأوردر بيبقى cancelled ومعاه السبب (مش بيتمسح)
  Future<void> rejectOrder(String id, String reason) =>
      _service.rejectOrderWithReason(id, reason);

  /// Confirm handover: الأوردر بيتقفل pickedUp ومعاه staffConfirmed
  Future<void> confirmHandover(String id) =>
      _service.confirmHandoverByStaff(id);

  // ---------- Prices (لسه محلي) ----------
  void setPrice(String productName, int price) => emit(state.copyWith(
        products: [
          for (final p in state.products)
            p.name == productName ? p.copyWith(price: price) : p,
        ],
      ));

  @override
  Future<void> close() {
    _ordersSub?.cancel();
    _insideSub?.cancel();
    return super.close();
  }
}