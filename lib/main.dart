import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get/get.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:no_pain_no_grad/gym/view/admin_view/features/control_on_users/cubit/cubit/users_cubit.dart';
import 'package:no_pain_no_grad/gym/view/admin_view/features/control_on_users/hive_helper/user_hive_helper.dart';
import 'package:no_pain_no_grad/gym/view/admin_view/features/gym&bar/cubit/cubit/bar_cubit.dart'
    as admin_bar;
import 'package:no_pain_no_grad/gym/view/admin_view/features/gym&bar/hive_helper/hive_helper.dart';
import 'package:no_pain_no_grad/gym/view/customer_view/coach/cubit/cubit/coach_cubit.dart';
import 'package:no_pain_no_grad/gym/view/customer_view/coach/hive_helper/coach_hive_helper.dart';
import 'package:no_pain_no_grad/gym/view/customer_view/gym_bar/cubit/cubit/bar_cubit.dart'
    as customer_bar;
import 'package:no_pain_no_grad/gym/view/customer_view/gym_bar/hive_helper/bar_hive_helper.dart';
import 'package:no_pain_no_grad/gym/view/customer_view/log_in/auth_hive_helper.dart';
import 'package:no_pain_no_grad/gym/view/customer_view/log_in/cubit/cubit/auth_cubit.dart';
import 'package:no_pain_no_grad/gym/view/customer_view/log_in/view/login_page.dart'
    show LoginPage;
import 'package:no_pain_no_grad/gym/core/models/occupancy/occupancy_store.dart';
import 'package:no_pain_no_grad/gym/view/admin_view/features/policies/clinet_model.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:no_pain_no_grad/firebase_options.dart';
import 'package:no_pain_no_grad/gym/view/coach_view/data/firebase/coaching_repository.dart';
import 'package:no_pain_no_grad/gym/view/coach_view/screens/1d/screen_1d.dart';
import 'package:no_pain_no_grad/gym/view/coach_view/screens/2d/screen_2d.dart';
import 'package:no_pain_no_grad/gym/view/coach_view/screens/8a/screen_8a.dart';
import 'package:no_pain_no_grad/gym/view/coach_view/state/coaching_state.dart';
import 'package:no_pain_no_grad/gym/view/coach_view/widgets/coaching_pending_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    
    options: DefaultFirebaseOptions.currentPlatform,
  );
  await Hive.initFlutter();

  // صناديق الجيم بتاعت الأسعار والإشغال
  await Hive.openBox('gymBox');
 await PlansRepository.loadSavedPrices();
 await OccupancyStore.instance.load();

  // صناديق الأدمن وتسجيل الدخول
  await Hive.openBox(AuthHiveHelper.authBox);
  await AuthHiveHelper.getSession();
  final coachingRepository =
      await CoachingRepository.load(AuthHiveHelper.memberId);
  final coachingState = CoachingState(repository: coachingRepository);
  await UserHiveHelper.init();
  await AdminbarHiveHelper.init();

  // صناديق الكاستمر (البار والكوتش)
  if (!Hive.isBoxOpen(BarHiveHelper.barBox)) {
    await Hive.openBox(BarHiveHelper.barBox);
  }
  if (!Hive.isBoxOpen(CoachHiveHelper.coachBox)) {
    await Hive.openBox(CoachHiveHelper.coachBox);
  }

  runApp(MyApp(coachingState: coachingState));
}

class MyApp extends StatelessWidget {
  const MyApp({this.coachingState, super.key});

  final CoachingState? coachingState;

  @override
  Widget build(BuildContext context) {
    final activeCoachingState = coachingState ?? CoachingState();
    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthCubit>(
          create: (_) => AuthCubit(),
        ),
        BlocProvider<UserCubit>(
          create: (_) => UserCubit()..getUsers(),
        ),
        BlocProvider<admin_bar.BarCubit>(
          create: (_) => admin_bar.BarCubit()..getBarSettings(),
        ),
        BlocProvider<customer_bar.BarCubit>(
          create: (_) => customer_bar.BarCubit()..getBar(),
        ),
        BlocProvider<CoachCubit>(
          create: (_) => CoachCubit()..getCoaches(),
        ),
      ],
      child: GetMaterialApp(
        debugShowCheckedModeBanner: false,
        home: const LoginPage(),
        builder: (context, child) => BlocProvider.value(
          value: activeCoachingState,
          child: child ?? const SizedBox.shrink(),
        ),
        routes: {
          '/8A': (_) => const Screen8A(large: true),
          '/1D': (_) => const Screen1D(large: true),
          '/2D': (_) => const Screen2D(large: true),
          // Keep the missing screen routes stable for the later merge.
          '/4D': (_) => const CoachingPendingScreen(title: 'Coach home'),
          '/coach-train': (_) =>
              const CoachingPendingScreen(title: 'Coach training'),
          '/coach-bar': (_) => const CoachingPendingScreen(title: 'Coach bar'),
          '/coach-order': (_) =>
              const CoachingPendingScreen(title: 'Coach order'),
          '/5D': (_) => const CoachingPendingScreen(title: 'Clients'),
          '/6D': (_) => const CoachingPendingScreen(title: 'Client plan'),
          '/7D': (_) => const CoachingPendingScreen(title: 'Chats'),
          '/8D': (_) => const CoachingPendingScreen(title: 'Other coaches'),
          '/9D': (_) => const CoachingPendingScreen(title: 'Online coaching'),
          '/10D': (_) => const CoachingPendingScreen(title: 'Coach profile'),
        },
      ),
    );
  }
}
