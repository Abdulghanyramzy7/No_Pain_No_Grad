import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/services/firestore_service.dart';
import '../../../../customer_view/features/log_in/hive_helper/auth_hive_helper.dart';
import '../../../core/view/app_theme.dart';
import '../../../core/repository/coach_bar_availability.dart';
import '../../../core/cubit/coach_bar_cubit.dart';
import '../../../core/view/widgets/coaching_widgets.dart';
import '../../../core/view/widgets/phone_mockup.dart';

class CoachOrderTrackingScreen extends StatefulWidget {
  const CoachOrderTrackingScreen({this.large = false, super.key});

  final bool large;

  @override
  State<CoachOrderTrackingScreen> createState() =>
      _CoachOrderTrackingScreenState();
}

class _CoachOrderTrackingScreenState extends State<CoachOrderTrackingScreen> {
  late final CoachOrdersCubit _ordersCubit;

  @override
  void initState() {
    super.initState();
    _ordersCubit = CoachOrdersCubit(AuthHiveHelper.memberId);
  }

  @override
  void dispose() {
    _ordersCubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<bool>(
        stream: coachBarAvailabilityStream(),
        initialData: true,
        builder: (context, barSnapshot) {
          if (barSnapshot.hasError || !(barSnapshot.data ?? true)) {
            return PhoneMockup(
              screenId: 'coach-order',
              title: 'Order tracking',
              large: widget.large,
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ScreenHeading('My orders', eyebrow: 'Order tracking'),
                  UiCard(child: Text('Bar service is currently unavailable.')),
                ],
              ),
            );
          }
          return BlocBuilder<CoachOrdersCubit, CoachOrdersState>(
            bloc: _ordersCubit,
            builder: (context, ordersState) {
              final requestedId = ModalRoute.of(context)?.settings.arguments;
              final orders = ordersState.orders;
              final selected = requestedId is String
                  ? orders
                      .where((order) => order['id'] == requestedId)
                      .firstOrNull
                  : null;

              return PhoneMockup(
                screenId: 'coach-order',
                title: 'Order tracking',
                large: widget.large,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ScreenHeading(
                      selected == null
                          ? 'My orders'
                          : 'Order #${(requestedId as String).substring(0, 6)}',
                      eyebrow: 'Order tracking',
                      trailing: selected == null
                          ? null
                          : StatusPill(
                              _statusLabel(selected['status']),
                              positive: selected['status'] == 'ready',
                            ),
                    ),
                    if (ordersState.isLoading)
                      const Center(child: CircularProgressIndicator()),
                    if (ordersState.hasError)
                      const UiCard(
                        child:
                            Text('Unable to load your orders. Please retry.'),
                      ),
                    if (!ordersState.hasError &&
                        !ordersState.isLoading &&
                        orders.isEmpty)
                      const UiCard(child: Text('You have no Bar orders yet.')),
                    if (requestedId is String &&
                        !ordersState.isLoading &&
                        !ordersState.hasError &&
                        selected == null)
                      const UiCard(
                        child:
                            Text('That order was not found in your account.'),
                      ),
                    if (selected != null)
                      _OrderDetails(orderId: requestedId as String),
                    for (final order in orders)
                      if (order['id'] != requestedId)
                        InkWell(
                          onTap: () => Navigator.of(context).pushNamed(
                            '/coach-order',
                            arguments: order['id'],
                          ),
                          child: UiCard(
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.receipt_long_outlined,
                                  color: AppTheme.teal,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Order ${(order['id'] as String).substring(0, 6)}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                StatusPill(
                                  (order['status'] ?? 'placed')
                                      .toString()
                                      .toUpperCase(),
                                ),
                              ],
                            ),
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

class _OrderDetails extends StatelessWidget {
  const _OrderDetails({required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context) => StreamBuilder<Map<String, dynamic>?>(
        stream: FirestoreService().orderStream(orderId),
        builder: (context, snapshot) {
          final order = snapshot.data;
          final status = (order?['status'] ?? 'placed').toString();
          final rawItems = order?['items'];
          final items = rawItems is List
              ? rawItems.whereType<Map>().toList()
              : const <Map>[];
          final total = (order?['total'] as num?)?.toDouble() ?? 0;
          if (snapshot.hasError) {
            return const UiCard(child: Text('Unable to load order details.'));
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (order == null) {
            return const UiCard(
                child: Text('This order is no longer available.'));
          }
          if (order['userId'] != AuthHiveHelper.memberId) {
            return const UiCard(
              child: Text('This order does not belong to your account.'),
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _OrderProgress(status: status),
              for (final item in items)
                UiCard(
                  padding: const EdgeInsets.all(10),
                  margin: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppTheme.paleTeal,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          '☕',
                          style: TextStyle(fontSize: 22),
                        ),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${item['title'] ?? item['productTitle']}',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            Text(
                              'Qty ${item['quantity']}',
                              style: const TextStyle(
                                color: AppTheme.mute,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        'EGP ${(((item['price'] as num?) ?? 0) * ((item['quantity'] as num?) ?? 0)).toStringAsFixed(2)}',
                      ),
                    ],
                  ),
                ),
              UiCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Payment',
                      style: TextStyle(color: AppTheme.mute, fontSize: 10),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Pay at the gym · EGP ${total.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      );
}

String _statusLabel(Object? value) {
  switch (value?.toString().toLowerCase()) {
    case 'placed':
      return 'PLACED';
    case 'preparing':
      return 'PREPARING';
    case 'ready':
      return 'READY';
    case 'picked_up':
    case 'picked up':
      return 'PICKED UP';
    default:
      return (value ?? 'placed').toString().toUpperCase();
  }
}

class _OrderProgress extends StatelessWidget {
  const _OrderProgress({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    const steps = ['Placed', 'Preparing', 'Ready for pickup', 'Picked up'];
    final normalizedStatus = status.toLowerCase();
    final current = switch (normalizedStatus) {
      'preparing' => 1,
      'ready' => 2,
      'picked_up' || 'picked up' => 3,
      _ => 0,
    };
    return UiCard(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
      child: Column(
        children: [
          for (var i = 0; i < steps.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  Icon(
                    i < current ? Icons.check_circle : Icons.circle,
                    size: 18,
                    color: i <= current ? AppTheme.teal : AppTheme.line,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      steps[i],
                      style: TextStyle(
                        color: i <= current ? AppTheme.ink : AppTheme.mute,
                        fontWeight:
                            i == current ? FontWeight.w700 : FontWeight.w400,
                      ),
                    ),
                  ),
                  if (i == current && normalizedStatus == 'preparing')
                    const Text(
                      'Ready in about 3 min',
                      style: TextStyle(color: AppTheme.mute, fontSize: 9),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
