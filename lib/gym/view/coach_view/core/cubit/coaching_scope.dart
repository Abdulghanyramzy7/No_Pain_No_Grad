import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import './coaching_state.dart';

class CoachingScope extends StatelessWidget {
  const CoachingScope({required this.cubit, required this.child, super.key});

  final CoachingState cubit;
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      BlocProvider.value(value: cubit, child: child);

  static CoachingState of(BuildContext context) {
    final state = context.read<CoachingState>();
    unawaited(state.ensureActiveMemberLoaded());
    return state;
  }
}
