import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hive/hive.dart';
import 'package:meta/meta.dart';
import 'package:no_pain_no_grad/gym/core/services/firestore_service.dart';
import 'package:no_pain_no_grad/gym/view/customer_view/features/log_in/hive_helper/auth_hive_helper.dart';
part './check_in_out_state.dart';

class CheckInOutCubit extends Cubit<CheckInOutState> {
  CheckInOutCubit(this.selectedTab) : super(CheckInOutInitial());

  int selectedTab;
  bool isAutoCheckOutOn =
      Hive.box('gymBox').get('autoCheckOut', defaultValue: true);

  void changeTab(int tab) {
    selectedTab = tab;
    emit(CheckInOutChangedState());
  }

  void toggleAutoCheckOut(bool val) {
    isAutoCheckOutOn = val;
    Hive.box('gymBox').put('autoCheckOut', val);
    emit(CheckInOutChangedState());
  }
  Future<void> checkIn() async {
    await FirestoreService().checkIn(AuthHiveHelper.memberId);
    changeTab(1);
  }

  Future<void> checkOut() async {
    await FirestoreService().checkOut(AuthHiveHelper.memberId);
    changeTab(0);
  }
}