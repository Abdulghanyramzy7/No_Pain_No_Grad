import 'package:flutter/material.dart';

import '../../../core/view/widgets/coaching_widgets.dart';
import '../../../core/view/widgets/phone_mockup.dart';
import 'package:no_pain_no_grad/gym/view/coach_view/features/2d/models/workout_model.dart';
import './widgets/member_training_widgets.dart';

class Screen2D extends StatelessWidget {
  const Screen2D({this.large = false, super.key});

  final bool large;

  @override
  Widget build(BuildContext context) => PhoneMockup(
    screenId: '2D',
    title: 'Online training',
    large: large,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const ScreenHeading(
          'Online training',
          eyebrow: 'with Coach Mohamed',
          trailing: StatusPill('ONLINE'),
        ),
        NextLiveSessionCard(
          onJoin: () => Navigator.of(context).pushNamed('/1D'),
        ),
        const OnlinePlanCard(),
        const WorkoutCard(
          WorkoutModel(
            day: 'Mon',
            title: 'Legs · Video',
            detail: '40 min',
            done: true,
          ),
        ),
        const WorkoutCard(
          WorkoutModel(day: 'Fri', title: 'Back · Voice', detail: '6:00 PM'),
        ),
        PrimaryButton(
          label: 'Message',
          icon: Icons.chat_bubble_outline,
          outline: true,
          compact: true,
          onPressed: () => Navigator.of(context).pushNamed('/8A'),
        ),
      ],
    ),
  );
}
