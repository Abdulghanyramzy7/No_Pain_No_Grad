import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'dart:async';

import '../models/coach_directory_model.dart';
import '../../../../../core/services/firestore_service.dart';
import '../../../../admin_view/core/model/user_model.dart';

class CoachDirectoryController extends Cubit<int> {
  CoachDirectoryController()
      : queryController = TextEditingController(),
        super(0) {
    _loadCoaches();
  }

  final TextEditingController queryController;

  List<CoachDirectoryModel> coaches = const [];
  bool isLoading = true;
  String? errorMessage;

  Future<void> _loadCoaches() async {
    try {
      final users = await FirestoreService().getUsers();
      coaches = users
          .where((user) => user.role == UserRole.coach)
          .map(
            (user) => CoachDirectoryModel(
              initial: user.name.isEmpty ? '?' : user.name[0].toUpperCase(),
              name: user.name,
              specialty: user.specialization ?? 'Coach',
              status: user.statusLabel,
            ),
          )
          .toList();
    } catch (error) {
      coaches = const [];
      errorMessage = 'Unable to load coach directory: $error';
    }
    isLoading = false;
    if (!isClosed) emit(state + 1);
  }

  List<CoachDirectoryModel> get visibleCoaches {
    final query = queryController.text.trim().toLowerCase();
    if (query.isEmpty) return coaches;
    return coaches.where((coach) {
      return '${coach.name} ${coach.specialty}'.toLowerCase().contains(query);
    }).toList();
  }

  void refreshSearch() => emit(state + 1);

  void dispose() {
    queryController.dispose();
    unawaited(close());
  }
}
