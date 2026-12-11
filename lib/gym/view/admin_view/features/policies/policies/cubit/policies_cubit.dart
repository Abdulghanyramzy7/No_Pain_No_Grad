import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:no_pain_no_grad/gym/core/services/firestore_service.dart';
import 'package:no_pain_no_grad/gym/view/admin_view/core/model/user_model.dart';
import 'package:no_pain_no_grad/gym/view/admin_view/features/policies/model/clinet_model.dart';
import './policies_state.dart';

class PoliciesCubit extends Cubit<PoliciesState> {
  PoliciesCubit()
      : super(PoliciesState(plans: PlansRepository.plans, clients: [])) {
    loadClients();
  }

  Future<void> loadClients() async {
    final users = await FirestoreService().getUsers();
    final clients = users
        .where((u) =>
            u.role == UserRole.client && u.status != AccountStatus.terminated)
        .map((u) {
      final start = u.subscriptionStartDate;
      final day = start != null
          ? DateTime.now().difference(start).inDays
          : (u.daysElapsed ?? 0);
      return ClientModel(
        id: u.id,
        name: u.name,
        planType: u.subscriptionPlan ?? 'Monthly',
        currentDay: day,
      );
    }).toList();
    emit(PoliciesState(plans: state.plans, clients: clients));
  }

  void updatePrice(PlanModel plan, int newPrice) {
    plan.price = newPrice;
    PlansRepository.savePrice(plan);
    emit(PoliciesState(plans: state.plans, clients: state.clients));
  }

  // نستخدمها لما نرجع من صفحة تفاصيل العميل
  void refresh() {
    emit(PoliciesState(plans: state.plans, clients: state.clients));
  }
}