import 'package:flutter_bloc/flutter_bloc.dart';

import 'dart:async';

class PlanEditorController extends Cubit<int> {
  PlanEditorController([List<double>? loads])
    : loads = List<double>.of(loads ?? const [65, 50, 22]),
      super(0);

  final List<double> loads;

  void adjust(int index, double delta) {
    if (index < 0 || index >= loads.length) return;
    loads[index] = (loads[index] + delta).clamp(0, 1000).toDouble();
    emit(state + 1);
  }

  void dispose() => unawaited(close());
}
