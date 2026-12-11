import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/services/firestore_service.dart';
import '../../../../customer_view/features/log_in/hive_helper/auth_hive_helper.dart';
import '../../../../customer_view/features/log_in/cubit/auth_cubit.dart';
import '../../../../customer_view/features/log_in/view/login_page.dart';
import '../../../core/view/widgets/coaching_widgets.dart';
import '../../../core/view/widgets/phone_mockup.dart';
import './widgets/coach_profile_widgets.dart';
import './widgets/profile_stat_card.dart';
import './widgets/profile_menu_card.dart';

class Screen10D extends StatelessWidget {
  const Screen10D({this.large = false, super.key});

  final bool large;

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>?>(
        future: FirestoreService().getUserById(AuthHiveHelper.memberId),
        builder: (context, snapshot) {
          final user = snapshot.data;
          final name = (user?['name'] ?? '').toString();
          final specialty = (user?['specialization'] ?? '').toString();
          final endDateValue = user?['contractEndDate'];
          final endDate =
              endDateValue is String ? DateTime.tryParse(endDateValue) : null;
          final daysLeft = endDate
              ?.difference(DateTime.now())
              .inDays
              .clamp(0, 100000)
              .toInt();
          final clientCount = (user?['clientsCount'] as num?)?.toInt();
          final onlineCount = (user?['onlineClientsCount'] as num?)?.toInt();
          final visitCount = (user?['visitsCount'] as num?)?.toInt();
          return PhoneMockup(
            screenId: '10D',
            title: 'Profile & contract',
            large: large,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ScreenHeading(
                  'Profile',
                  trailing: IconButton(
                    tooltip: 'Settings',
                    onPressed: () => showAppNotice(
                      context,
                      'Profile settings opened',
                    ),
                    icon: const Icon(Icons.settings_outlined, size: 18),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    children: [
                      AvatarBadge(name.isEmpty ? 'C' : name[0].toUpperCase()),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              snapshot.hasError
                                  ? 'Unable to load profile'
                                  : name.isEmpty
                                      ? 'Coach'
                                      : name,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              specialty.isEmpty
                                  ? 'Specialty unavailable'
                                  : specialty,
                              style: const TextStyle(
                                color: Color(0xFF6B7886),
                                fontSize: 9,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const StatusPill('COACH'),
                    ],
                  ),
                ),
                ContractCard(
                  daysLeft: daysLeft,
                  endDate: endDate == null
                      ? null
                      : MaterialLocalizations.of(context)
                          .formatMediumDate(endDate.toLocal()),
                ),
                Row(
                  children: [
                    ProfileStatCard(
                      value: clientCount?.toString() ?? '—',
                      label: 'Clients',
                    ),
                    const SizedBox(width: 6),
                    ProfileStatCard(
                      value: onlineCount?.toString() ?? '—',
                      label: 'Online',
                    ),
                    const SizedBox(width: 6),
                    ProfileStatCard(
                      value: visitCount?.toString() ?? '—',
                      label: 'Visits',
                    ),
                  ],
                ),
                ProfileMenuCard(
                  onMyWorkout: () =>
                      Navigator.of(context).pushNamed('/coach-train'),
                  onOtherCoaches: () => Navigator.of(context).pushNamed('/8D'),
                  onLogOut: () async {
                    await context.read<AuthCubit>().logout();
                    if (!context.mounted) return;
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => const LoginPage()),
                      (_) => false,
                    );
                  },
                ),
              ],
            ),
          );
        },
      );
}
