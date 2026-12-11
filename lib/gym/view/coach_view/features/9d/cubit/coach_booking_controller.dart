import 'package:flutter_bloc/flutter_bloc.dart';

import 'dart:async';

class CoachBookingController extends Cubit<int> {
  CoachBookingController({this.acceptingBookings = true, this.requestDecision})
      : super(0);
  bool acceptingBookings;
  String? requestDecision;

  void toggleBookings() {
    acceptingBookings = !acceptingBookings;
    emit(state + 1);
  }

  void decideRequest(String decision) {
    requestDecision = decision;
    emit(state + 1);
  }

  void dispose() => unawaited(close());
}
