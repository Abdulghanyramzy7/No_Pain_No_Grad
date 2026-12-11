import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:no_pain_no_grad/gym/core/services/firestore_service.dart';
import 'package:no_pain_no_grad/gym/view/customer_view/features/log_in/hive_helper/auth_hive_helper.dart';
part './auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  AuthCubit() : super(AuthInitial());

  Future<void> login(
    String memberId,
    String password, {
    String role = "user",
  }) async {
    emit(AuthLoadingState());

    if (memberId.trim().isEmpty || password.isEmpty) {
      emit(AuthErrorState("Please fill in all fields"));
      return;
    }

    final id = memberId.trim();
    final userData = await FirestoreService().getUserById(id);
    // مؤقتا: الـ password 1234 لحد ما نعمل Firebase Auth
   
   if (userData == null || password != "1234") {
      emit(AuthErrorState("Wrong Member ID or password"));
      return;
    }

    final dbRole = (userData['role'] ?? 'client').toString();
    final selected = role == "user" ? "client" : role;
    final label = selected == "client" ? "member" : selected;

    if (dbRole != selected) {
      emit(AuthErrorState("This account isn't registered as $label"));
      return;
    }

    await AuthHiveHelper.saveSession(
      memberId.trim(),
      role: dbRole,
      name: (userData['name'] ?? '').toString(),
    );
    emit(AuthSuccessState(role: dbRole, memberId: id));
  }
  Future<void> logout() async {
    await AuthHiveHelper.clearSession();
    emit(AuthLogoutState());
  }
}
