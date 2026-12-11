import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'dart:async';

import '../models/client_model.dart';
import '../../../../../core/services/firestore_service.dart';
import '../../../../customer_view/features/log_in/hive_helper/auth_hive_helper.dart';
import '../../../../admin_view/core/model/user_model.dart';

class ClientDirectoryController extends Cubit<int> {
  ClientDirectoryController()
      : queryController = TextEditingController(),
        super(0) {
    _loadAssignedClients();
  }

  final TextEditingController queryController;
  String filter = 'All';

  List<ClientModel> clients = const [];
  bool isLoading = true;
  String? errorMessage;

  Future<void> _loadAssignedClients() async {
    try {
      final users = await FirestoreService().getUsers();
      final coachId = AuthHiveHelper.memberId;
      final coach = await FirestoreService().getUserById(coachId);
      final clientIds =
          (coach?['clientIds'] as List?)?.whereType<String>().toSet() ??
              const <String>{};
      clients = users
          .where(
            (user) =>
                user.role == UserRole.client &&
                (user.coachId == coachId || clientIds.contains(user.id)),
          )
          .map(
            (user) => ClientModel(
              initial: user.name.isEmpty ? '?' : user.name[0].toUpperCase(),
              name: user.name,
              activity: user.joinedDate.isEmpty
                  ? 'Membership'
                  : 'Joined ${user.joinedDate}',
              status: user.statusLabel,
              badge: '',
            ),
          )
          .toList();
    } catch (error) {
      clients = const [];
      errorMessage = 'Unable to load assigned clients: $error';
    }
    isLoading = false;
    if (!isClosed) emit(state + 1);
  }

  List<ClientModel> get visibleClients {
    final query = queryController.text.trim().toLowerCase();
    return clients.where((client) {
      final matchesName =
          query.isEmpty || client.name.toLowerCase().contains(query);
      final matchesFilter = switch (filter) {
        'Active' => client.status == 'Active',
        'Expiring' => client.status == 'Expiring',
        _ => true,
      };
      return matchesName && matchesFilter;
    }).toList();
  }

  void setFilter(String value) {
    if (filter == value) return;
    filter = value;
    emit(state + 1);
  }

  void refreshSearch() => emit(state + 1);

  void dispose() {
    queryController.dispose();
    unawaited(close());
  }
}
