import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/view/app_theme.dart';
import '../../../core/cubit/coaching_scope.dart';
import '../../../core/cubit/coaching_state.dart';
import '../../../core/view/widgets/coaching_widgets.dart';
import '../../../core/view/widgets/phone_mockup.dart';
import '../../2d/models/workout_model.dart';
import '../../2d/view/widgets/member_training_widgets.dart';

class CoachTrainScreen extends StatelessWidget {
  const CoachTrainScreen({this.large = false, super.key});

  final bool large;

  @override
  Widget build(BuildContext context) => PhoneMockup(
        screenId: 'coach-train',
        title: 'My training',
        large: large,
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ScreenHeading(
              'My training',
              eyebrow: 'Personal workout',
              trailing: StatusPill('COACH'),
            ),
            UiCard(
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Personal plan',
                        style: TextStyle(color: Color(0xFF6B7886), fontSize: 9),
                      ),
                      Text(
                        'Active',
                        style: TextStyle(
                          color: Color(0xFF1F9A85),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          'This week',
                          style:
                              TextStyle(color: Color(0xFF6B7886), fontSize: 9),
                        ),
                        Text(
                          '3 workouts',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            WorkoutCard(
              WorkoutModel(
                day: 'Mon',
                title: 'Push · Chest & shoulders',
                detail: '55 min · Completed',
                done: true,
              ),
            ),
            _ExerciseWeightCard('Bench Press'),
            _ExerciseWeightCard('Shoulder Press'),
            WorkoutCard(
              WorkoutModel(
                day: 'Wed',
                title: 'Pull · Back & arms',
                detail: '50 min · Today',
              ),
            ),
            _ExerciseWeightCard('Barbell Row'),
            _ExerciseWeightCard('Lat Pulldown'),
            WorkoutCard(
              WorkoutModel(
                day: 'Fri',
                title: 'Legs · Strength',
                detail: '60 min · Upcoming',
              ),
            ),
            _ExerciseWeightCard('Squat'),
            _ExerciseWeightCard('Romanian Deadlift'),
            UiCard(
              child: Row(
                children: [
                  Icon(Icons.bolt, color: Color(0xFFF4877B)),
                  SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      'Your personal training plan. No coach selection needed.',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}

class _ExerciseWeightCard extends StatelessWidget {
  const _ExerciseWeightCard(this.exercise);

  final String exercise;

  @override
  Widget build(BuildContext context) {
    final state = CoachingScope.of(context);
    return BlocBuilder<CoachingState, int>(
      bloc: state,
      builder: (context, _) {
        final weight = state.coachExerciseLoads[exercise] ?? 0;
        return UiCard(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          margin: const EdgeInsets.only(bottom: 7),
          child: Row(
            children: [
              const Icon(Icons.fitness_center, size: 17, color: AppTheme.teal),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  exercise,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Decrease $exercise weight',
                visualDensity: VisualDensity.compact,
                onPressed: () => state.adjustCoachExerciseLoad(exercise, -2.5),
                icon: const Icon(Icons.remove_circle_outline, size: 18),
              ),
              SizedBox(
                width: 48,
                child: Text(
                  '${weight == weight.roundToDouble() ? weight.toInt() : weight} kg',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Increase $exercise weight',
                visualDensity: VisualDensity.compact,
                onPressed: () => state.adjustCoachExerciseLoad(exercise, 2.5),
                icon: const Icon(
                  Icons.add_circle_outline,
                  size: 18,
                  color: AppTheme.coral,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
