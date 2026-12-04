
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:no_pain_no_grad/gym/view/barworker_view/cubit/state.dart';
import '../models.dart';

class GymCubit extends Cubit<GymState> {
  GymCubit()
      : super(const GymState(
          orders: [
            Order(
              id: 217,
              name: 'Ahmed Mohamed',
              items: 'Protein Shake · Chocolate ×1, Chicken Meal ×2',
              total: 210,
              ago: '3 min',
            ),
            Order(
              id: 216,
              name: 'Sara Hassan',
              items: 'Banana Oat Shake ×2',
              total: 120,
              ago: '6 min',
            ),
            Order(
              id: 213,
              name: 'Karim Samir',
              items: 'Banana Oat Shake · Peanut butter',
              total: 60,
              ago: '12 min',
              status: OrderStatus.ready,
            ),
          ],
          products: [
            Product('Protein Shake', 'Chocolate · 30 g protein', 70),
            Product('Banana Oat Shake', 'Peanut butter', 60),
            Product('Chicken Meal', 'Rice & vegetables', 120),
            Product('Protein Bar', '', 50),
          ],
        ));

  // ---------- Orders ----------
  void setByMember(bool value) => emit(state.copyWith(byMember: value));

  void setTab(OrderStatus tab) => emit(state.copyWith(tab: tab));

  void setStatus(int id, OrderStatus status) => emit(state.copyWith(
        orders: [
          for (final o in state.orders) o.id == id ? o.copyWith(status: status) : o,
        ],
      ));

  void markReady(int id) => emit(state.copyWith(
        orders: [
          for (final o in state.orders)
            o.id == id ? o.copyWith(status: OrderStatus.ready) : o,
        ],
        tab: OrderStatus.ready,
      ));

  void removeOrder(int id) => emit(state.copyWith(
        orders: state.orders.where((o) => o.id != id).toList(),
      ));

  
  void setPrice(String productName, int price) => emit(state.copyWith(
        products: [
          for (final p in state.products)
            p.name == productName ? p.copyWith(price: price) : p,
        ],
      ));
}











// import 'package:flutter_bloc/flutter_bloc.dart';

// part 'gym_state.dart';

// class GymCubit extends Cubit<GymState> {
//   GymCubit() : super(GymInitial());
// }