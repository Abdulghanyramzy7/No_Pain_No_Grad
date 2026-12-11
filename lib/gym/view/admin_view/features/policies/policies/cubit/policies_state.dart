import 'package:no_pain_no_grad/gym/view/admin_view/features/policies/model/clinet_model.dart';



class PoliciesState {
  final List<PlanModel> plans;
  final List<ClientModel> clients;

  PoliciesState({required this.plans, required this.clients});
}