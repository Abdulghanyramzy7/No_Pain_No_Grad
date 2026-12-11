import 'package:flutter/material.dart';

import '../../../../../core/services/firestore_service.dart';
import '../../../../customer_view/features/log_in/hive_helper/auth_hive_helper.dart';
import '../../../../admin_view/core/model/user_model.dart';
import '../../../core/cubit/coaching_scope.dart';
import '../../../core/repository/coach_bar_availability.dart';
import '../../../core/view/widgets/coaching_widgets.dart';
import '../../../core/view/widgets/phone_mockup.dart';
import './widgets/coach_home_widgets.dart';
import './widgets/coach_session_card.dart';
import './widgets/coach_shortcut_widget.dart';

class Screen4D extends StatefulWidget {
  const Screen4D({this.large = false, super.key});

  final bool large;

  @override
  State<Screen4D> createState() => _Screen4DState();
}

class _Screen4DState extends State<Screen4D> {
  late final Future<_CoachHomeData> _homeData;

  @override
  void initState() {
    super.initState();
    _homeData = _loadHomeData();
  }

  Future<_CoachHomeData> _loadHomeData() async {
    final users = await FirestoreService().getUsers();
    final coach = await FirestoreService().getUserById(AuthHiveHelper.memberId);
    final clientIds =
        (coach?['clientIds'] as List?)?.whereType<String>().toSet() ??
            const <String>{};
    final clients = users
        .where(
          (user) =>
              user.role == UserRole.client &&
              (user.coachId == AuthHiveHelper.memberId ||
                  clientIds.contains(user.id)),
        )
        .toList();
    return _CoachHomeData(
      name: (coach?['name'] ?? 'Coach').toString(),
      clients: clients,
    );
  }

  @override
  Widget build(BuildContext context) {
    CoachingScope.of(context);
    return FutureBuilder<_CoachHomeData>(
      future: _homeData,
      builder: (context, snapshot) {
        final data = snapshot.data;
        final clients = data?.clients ?? const <UserModel>[];
        return PhoneMockup(
          screenId: '4D',
          title: 'Coach home',
          large: widget.large,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ScreenHeading(
                data?.name ?? 'Coach',
                eyebrow: 'Good evening',
                trailing: const StatusPill('COACH'),
              ),
              const GymOccupancyCard(),
              StreamBuilder<bool>(
                stream: coachBarAvailabilityStream(),
                initialData: true,
                builder: (context, barSnapshot) => GridView.count(
                  crossAxisCount: 4,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 6,
                  crossAxisSpacing: 6,
                  childAspectRatio: 0.88,
                  children: [
                    CoachShortcutCard(
                      icon: Icons.fitness_center,
                      label: 'Train',
                      onTap: () =>
                          Navigator.of(context).pushNamed('/coach-train'),
                    ),
                    if (!barSnapshot.hasError && (barSnapshot.data ?? true))
                      CoachShortcutCard(
                        icon: Icons.local_cafe_outlined,
                        label: 'Bar',
                        onTap: () =>
                            Navigator.of(context).pushNamed('/coach-bar'),
                      ),
                    CoachShortcutCard(
                      icon: Icons.videocam,
                      label: 'Online',
                      onTap: () => Navigator.of(context).pushNamed('/9D'),
                    ),
                    CoachShortcutCard(
                      icon: Icons.people_outline,
                      label: 'Coaches',
                      onTap: () => Navigator.of(context).pushNamed('/8D'),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(0, 10, 0, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Today’s sessions',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '${clients.length}',
                      style: const TextStyle(
                        color: Color(0xFF6B7886),
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              if (snapshot.connectionState == ConnectionState.waiting)
                const Center(child: CircularProgressIndicator()),
              if (snapshot.hasError)
                const UiCard(
                  child: Text('Unable to load coach dashboard data.'),
                ),
              if (!snapshot.hasError &&
                  snapshot.connectionState != ConnectionState.waiting &&
                  clients.isEmpty)
                const UiCard(
                  child: Text('No assigned clients are available.'),
                ),
              if (data != null)
                for (final client in clients.take(5))
                  CoachSessionCard(
                    initial: client.name.isEmpty
                        ? '?'
                        : client.name[0].toUpperCase(),
                    name: client.name,
                    detail: client.summarySubtitle,
                    time: client.statusLabel,
                    onTap: () => showAppNotice(
                      context,
                      'The plan editor does not yet load the selected client.',
                    ),
                  ),
            ],
          ),
        );
      },
    );
  }
}

class _CoachHomeData {
  const _CoachHomeData({required this.name, required this.clients});

  final String name;
  final List<UserModel> clients;
}
