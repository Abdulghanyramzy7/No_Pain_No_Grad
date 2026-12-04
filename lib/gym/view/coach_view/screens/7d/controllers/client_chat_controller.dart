import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

@immutable
class ClientChatState {
  const ClientChatState({this.filter = 'All', this.selectedConversationId});

  final String filter;
  final String? selectedConversationId;

  ClientChatState copyWith({
    String? filter,
    String? selectedConversationId,
    bool clearSelection = false,
  }) =>
      ClientChatState(
        filter: filter ?? this.filter,
        selectedConversationId: clearSelection
            ? null
            : selectedConversationId ?? this.selectedConversationId,
      );
}

class ClientChatController extends Cubit<ClientChatState> {
  ClientChatController() : super(const ClientChatState());

  final messageController = TextEditingController();

  void setFilter(String filter) => emit(state.copyWith(filter: filter));

  void selectConversation(String? id) => emit(
        state.copyWith(selectedConversationId: id, clearSelection: id == null),
      );

  void refreshSearch() => emit(state.copyWith());

  void clear() => messageController.clear();

  void dispose() {
    messageController.dispose();
    unawaited(close());
  }
}
