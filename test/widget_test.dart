import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:no_pain_no_grad/gym/view/admin_view/features/overview/view/overview_page.dart';
import 'package:no_pain_no_grad/gym/view/barworker_view/features/barworker/view/Screen.dart';
import 'package:no_pain_no_grad/gym/view/barworker_view/features/barworker/cubit/cubit.dart';
import 'package:no_pain_no_grad/gym/view/coach_view/features/4d/view/coach_bar_screen.dart';
import 'package:no_pain_no_grad/gym/view/coach_view/features/4d/view/coach_order_tracking_screen.dart';
import 'package:no_pain_no_grad/gym/view/coach_view/features/4d/view/coach_train_screen.dart';
import 'package:no_pain_no_grad/gym/view/coach_view/features/4d/view/screen_4d.dart';
import 'package:no_pain_no_grad/gym/view/coach_view/features/5d/view/screen_5d.dart';
import 'package:no_pain_no_grad/gym/view/coach_view/features/6d/view/screen_6d.dart';
import 'package:no_pain_no_grad/gym/view/coach_view/features/7d/view/screen_7d.dart';
import 'package:no_pain_no_grad/gym/view/coach_view/features/8d/view/screen_8d.dart';
import 'package:no_pain_no_grad/gym/view/coach_view/features/9d/view/screen_9d.dart';
import 'package:no_pain_no_grad/gym/view/coach_view/features/10d/view/screen_10d.dart';
import 'package:no_pain_no_grad/gym/view/coach_view/core/cubit/coaching_state.dart';
import 'package:no_pain_no_grad/gym/view/coach_view/core/view/widgets/phone_mockup.dart';
import 'package:no_pain_no_grad/gym/view/customer_view/features/home/view/home.dart';
import 'package:no_pain_no_grad/gym/view/customer_view/features/log_in/hive_helper/auth_hive_helper.dart';
import 'package:no_pain_no_grad/gym/view/customer_view/features/log_in/cubit/auth_cubit.dart';
import 'package:no_pain_no_grad/gym/view/customer_view/features/log_in/view/login_page.dart';
import 'package:no_pain_no_grad/main.dart'
    show MyApp, createAppRoutes, initialHomeForRole;

void main() {
  setUp(() {
    AuthHiveHelper.isLoggedIn = false;
    AuthHiveHelper.memberId = '';
    AuthHiveHelper.userRole = 'user';
  });

  testWidgets('app startup shows login when there is no saved session',
      (tester) async {
    final coachingState = CoachingState();
    addTearDown(coachingState.close);

    await tester.pumpWidget(
      MyApp(
        coachingState: coachingState,
        loadDataProviders: false,
      ),
    );

    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.text('PLATE'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
  });

  test('startup and login role destinations preserve all supported roles', () {
    expect(initialHomeForRole(null), isA<LoginPage>());
    expect(initialHomeForRole('coach'), isA<Screen4D>());
    expect(initialHomeForRole('client'), isA<CustomerHome>());
    expect(initialHomeForRole('barWorker'), isA<BlocProvider<GymCubit>>());
    expect(initialHomeForRole('admin'), isA<AdminOverviewPage>());

    expect(loginDestinationForRole('coach'), isA<Screen4D>());
    expect(loginDestinationForRole('client'), isA<CustomerHome>());
    final barWorkerDestination =
        loginDestinationForRole('barWorker') as BlocProvider<GymCubit>;
    expect(barWorkerDestination.child, isA<Shell>());
    expect(loginDestinationForRole('admin'), isA<AdminOverviewPage>());
    expect(loginDestinationForRole('unknown'), isNull);
  });

  testWidgets('app route table maps every Coach screen and shortcut',
      (tester) async {
    final routes = createAppRoutes();
    const coachRouteNames = [
      '/4D',
      '/5D',
      '/6D',
      '/7D',
      '/8D',
      '/9D',
      '/10D',
      '/coach-bar',
      '/coach-order',
      '/coach-train',
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            expect(routes.keys, containsAll(coachRouteNames));
            expect(routes['/4D']!(context), isA<Screen4D>());
            expect(routes['/5D']!(context), isA<Screen5D>());
            expect(routes['/6D']!(context), isA<Screen6D>());
            expect(routes['/7D']!(context), isA<Screen7D>());
            expect(routes['/8D']!(context), isA<Screen8D>());
            expect(routes['/9D']!(context), isA<Screen9D>());
            expect(routes['/10D']!(context), isA<Screen10D>());
            expect(routes['/coach-bar']!(context), isA<CoachBarScreen>());
            expect(
              routes['/coach-order']!(context),
              isA<CoachOrderTrackingScreen>(),
            );
            expect(routes['/coach-train']!(context), isA<CoachTrainScreen>());
            return const SizedBox.shrink();
          },
        ),
      ),
    );
  });

  testWidgets('Coach bottom navigation requests the configured routes',
      (tester) async {
    final cases = {
      'Clients': '/5D',
      'Chat': '/7D',
      'Bar': '/coach-bar',
      'Profile': '/10D',
    };

    for (final entry in cases.entries) {
      final requestedRoutes = <String?>[];
      await tester.pumpWidget(
        MaterialApp(
          onGenerateRoute: (settings) {
            requestedRoutes.add(settings.name);
            return MaterialPageRoute<void>(
              settings: settings,
              builder: (_) => const Scaffold(
                body: PhoneMockup(
                  screenId: '4D',
                  title: 'Coach home',
                  child: Text('Coach content'),
                ),
              ),
            );
          },
          home: const Scaffold(
            body: PhoneMockup(
              screenId: '4D',
              title: 'Coach home',
              child: Text('Coach content'),
            ),
          ),
        ),
      );

      await tester.tap(find.text(entry.key));
      await tester.pumpAndSettle();

      expect(requestedRoutes.last, entry.value);
    }
  });

  testWidgets('Coach login replaces the page using the authenticated role',
      (tester) async {
    final authCubit = _SuccessfulAuthCubit();
    addTearDown(authCubit.close);
    final destinationRoles = <String>[];

    await tester.pumpWidget(
      BlocProvider<AuthCubit>.value(
        value: authCubit,
        child: MaterialApp(
          home: LoginPage(
            destinationBuilder: (role) {
              destinationRoles.add(role);
              return Scaffold(body: Text('Destination: $role'));
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('Coach'));
    await tester.pump();
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(destinationRoles, ['coach']);
    expect(find.text('Destination: coach'), findsOneWidget);
  });

  test('Coach state mutations work locally without Firebase', () async {
    final state = CoachingState();
    addTearDown(state.close);
    final messageCount = state.conversationMessages('client-ahmed').length;

    state.adjustLoad(0, 2.5);
    state.toggleBookings();
    state.decideRequest('Accepted');
    state.addConversationMessage('client-ahmed', 'Local test message');

    expect(state.loads.first, 67.5);
    expect(state.acceptingBookings, isFalse);
    expect(state.requestDecision, 'Accepted');
    expect(
      state.conversationMessages('client-ahmed'),
      hasLength(messageCount + 1),
    );
  });
}

class _SuccessfulAuthCubit extends AuthCubit {
  @override
  Future<void> login(
    String memberId,
    String password, {
    String role = 'user',
  }) async {
    emit(
      AuthSuccessState(
        role: role == 'user' ? 'client' : role,
        memberId: memberId,
      ),
    );
  }
}
