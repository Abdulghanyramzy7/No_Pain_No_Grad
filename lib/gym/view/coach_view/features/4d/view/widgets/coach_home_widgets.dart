import 'package:flutter/material.dart';

import '../../../../../../core/services/firestore_service.dart';
import '../../../../core/view/widgets/coaching_widgets.dart';

class GymOccupancyCard extends StatelessWidget {
  const GymOccupancyCard({super.key});

  @override
  Widget build(BuildContext context) => StreamBuilder<int>(
        stream: FirestoreService().insideCountStream(),
        builder: (context, countSnapshot) {
          final count = countSnapshot.data;
          return FutureBuilder<Map<String, dynamic>?>(
            future: FirestoreService().getOccupancy(),
            builder: (context, occupancySnapshot) {
              final occupancy = occupancySnapshot.data;
              final max = (occupancy?['max'] as num?)?.toInt();
              final percent = max == null || max <= 0 || count == null
                  ? null
                  : (count / max).clamp(0.0, 1.0);
              final lightLimit = (occupancy?['l0'] as num?)?.toInt();
              final moderateLimit = (occupancy?['l1'] as num?)?.toInt();
              final level =
                  count == null || lightLimit == null || moderateLimit == null
                      ? 'Unavailable'
                      : count >= moderateLimit
                          ? 'Busy'
                          : count >= lightLimit
                              ? 'Moderate'
                              : 'Light';
              return UiCard(
                child: Column(
                  children: [
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'Inside the gym now',
                            style: TextStyle(
                              color: Color(0xFF6B7886),
                              fontSize: 10,
                            ),
                          ),
                        ),
                        StatusPill('● Live', positive: true),
                      ],
                    ),
                    const SizedBox(height: 7),
                    if (countSnapshot.hasError || occupancySnapshot.hasError)
                      const Padding(
                        padding: EdgeInsets.only(top: 6),
                        child: Text(
                          'Unable to load live gym occupancy.',
                          style: TextStyle(
                            color: Color(0xFF6B7886),
                            fontSize: 9,
                          ),
                        ),
                      ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          count?.toString() ?? '—',
                          style: const TextStyle(
                            color: Color(0xFFF4877B),
                            fontSize: 44,
                            height: 1,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            percent == null
                                ? 'people · $level'
                                : 'people · ${(percent * 100).round()}%\n$level',
                            textAlign: TextAlign.right,
                            style: const TextStyle(
                              color: Color(0xFF6B7886),
                              fontSize: 10,
                              height: 1.65,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: const BorderRadius.all(Radius.circular(9)),
                      child: LinearProgressIndicator(
                        value: percent ?? 0,
                        minHeight: 5,
                        backgroundColor: const Color(0xFFE3ECEA),
                        color: const Color(0xFF5FD0BF),
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      );
}
