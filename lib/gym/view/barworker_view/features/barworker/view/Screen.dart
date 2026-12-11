import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:no_pain_no_grad/gym/view/barworker_view/features/barworker/cubit/cubit.dart';
import 'package:no_pain_no_grad/gym/view/barworker_view/features/barworker/cubit/state.dart';
import 'package:no_pain_no_grad/gym/view/barworker_view/features/barworker/models/model.dart';
import 'package:no_pain_no_grad/gym/view/barworker_view/core/view/widget.dart';
import 'package:no_pain_no_grad/gym/view/coach_view/core/repository/coach_bar_availability.dart';

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int i = 0;
  late final Stream<bool> _barServiceStream;

  final Widget _ordersTab = Navigator(
    onGenerateRoute: (_) =>
        MaterialPageRoute(builder: (_) => const OrdersScreen()),
  );

  @override
  void initState() {
    super.initState();
    _barServiceStream = coachBarAvailabilityStream();
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<bool>(
        stream: _barServiceStream,
        initialData: true,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Scaffold(
              body: Center(
                child: Text('Unable to verify bar availability.'),
              ),
            );
          }
          if (!(snapshot.data ?? true)) {
            return const Scaffold(
              body: Center(child: Text('The bar service is currently closed.')),
            );
          }
          return BlocListener<GymCubit, GymState>(
            listener: (context, state) {
              final message = state.errorMessage;
              if (message != null) {
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(SnackBar(content: Text(message)));
              }
            },
            child: Scaffold(
              body: SafeArea(
                child: IndexedStack(index: i, children: [
                  _ordersTab,
                  const StockScreen(),
                  const PricesScreen(),
                  const CrowdScreen(),
                ]),
              ),
              bottomNavigationBar: NavigationBar(
                selectedIndex: i,
                onDestinationSelected: (v) => setState(() => i = v),
                destinations: const [
                  NavigationDestination(
                      icon: Icon(Icons.receipt_long), label: 'Orders'),
                  NavigationDestination(
                      icon: Icon(Icons.inventory_2), label: 'Stock'),
                  NavigationDestination(
                      icon: Icon(Icons.sell), label: 'Prices'),
                  NavigationDestination(
                      icon: Icon(Icons.groups), label: 'Crowd'),
                ],
              ),
            ),
          );
        },
      );
}

class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<GymCubit, GymState>(
      builder: (context, s) =>
          ListView(padding: const EdgeInsets.all(14), children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 4, 12),
          child:
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('Orders',
                style: TextStyle(
                    fontSize: 26, fontWeight: FontWeight.w800, color: ink)),
            IconButton(
              style: IconButton.styleFrom(backgroundColor: Colors.white),
              onPressed: () =>
                  context.read<GymCubit>().setByMember(!s.byMember),
              icon: const Icon(Icons.timer_outlined, color: ink),
            ),
          ]),
        ),
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: false, label: Text('All orders')),
            ButtonSegment(value: true, label: Text('By member')),
          ],
          selected: {s.byMember},
          showSelectedIcon: false,
          style: segStyle,
          onSelectionChanged: (v) =>
              context.read<GymCubit>().setByMember(v.first),
        ),
        const SizedBox(height: 12),
        if (s.byMember)
          MembersView(orders: s.orders)
        else
          AllOrdersView(state: s),
      ]),
    );
  }
}

class AllOrdersView extends StatelessWidget {
  const AllOrdersView({super.key, required this.state});
  final GymState state;

  @override
  Widget build(BuildContext context) {
    final list = state.visibleOrders;
    final ratio = state.capacity == 0
        ? 0.0
        : (state.inside / state.capacity).clamp(0.0, 1.0);
    // TODO: الحدود دي مني؛ لو في حدود Busy/Moderate/Light في settings/occupancy استخدميها.
    final (crowdLabel, crowdBg, crowdFg) = ratio >= .75
        ? ('Packed', const Color(0xFFFFE3DF), const Color(0xFFC2453A))
        : ratio >= .4
            ? ('Moderate', const Color(0xFFFFF3D6), const Color(0xFF9A6B00))
            : ('Light', const Color(0xFFD8F5EC), const Color(0xFF1F8A73));

    return Column(children: [
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('LIVE FLOOR',
              style: TextStyle(color: Colors.grey, fontSize: 12)),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('${state.inside} people inside',
                style:
                    const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            tag(crowdLabel, crowdBg, crowdFg),
          ]),
          const SizedBox(height: 8),
          LinearProgressIndicator(
              value: ratio, color: coral, backgroundColor: mint, minHeight: 8),
        ]),
      ),
      SizedBox(
        width: double.infinity,
        child: SegmentedButton<OrderStatus>(
          segments: [
            for (final t in OrderStatus.values)
              ButtonSegment(
                  value: t, label: Text('${t.capitalized} ${state.count(t)}')),
          ],
          selected: {state.tab},
          showSelectedIcon: false,
          style: segStyle,
          onSelectionChanged: (v) => context.read<GymCubit>().setTab(v.first),
        ),
      ),
      const SizedBox(height: 12),
      if (state.loading)
        const Padding(
            padding: EdgeInsets.all(30),
            child: Center(child: CircularProgressIndicator()))
      else if (list.isEmpty)
        const Padding(
            padding: EdgeInsets.all(30),
            child: Center(child: Text('Nothing here yet.'))),
      for (final o in list) OrderCard(order: o),
    ]);
  }
}

class MembersView extends StatelessWidget {
  const MembersView({super.key, required this.orders});
  final List<Order> orders;

  static String _money(num v) => v
      .round()
      .toString()
      .replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');

  @override
  Widget build(BuildContext context) {
    // بنجمّع الأوردرات النشطة حسب العضو (userId)
    final byUser = <String, List<Order>>{};
    for (final o in orders) {
      byUser.putIfAbsent(o.userId, () => []).add(o);
    }
    final rows = [
      for (final os in byUser.values)
        (
          name: os.first.name,
          count: os.length,
          total: os.fold<double>(0, (s, o) => s + o.total),
        ),
    ]..sort((a, b) => b.total.compareTo(a.total));
    final grand = orders.fold<double>(0, (s, o) => s + o.total);

    Widget stat(String l, String v) => Expanded(
          child: Panel(
              child: Column(children: [
            Text(l, style: const TextStyle(color: Colors.grey, fontSize: 12)),
            Text(v,
                style:
                    const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          ])),
        );
    return Column(children: [
      Row(children: [
        stat('MEMBERS', '${rows.length}'),
        const SizedBox(width: 8),
        stat('ORDERS', '${orders.length}'),
        const SizedBox(width: 8),
        stat('TOTAL', _money(grand)),
      ]),
      if (rows.isEmpty)
        const Padding(
            padding: EdgeInsets.all(30),
            child: Center(child: Text('Nothing here yet.'))),
      for (final r in rows)
        Panel(
            child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(r.name,
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w800)),
                Text('${r.count} ${r.count == 1 ? 'order' : 'orders'}',
                    style: const TextStyle(color: Colors.grey)),
              ]),
              Text('EGP ${_money(r.total)}',
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w800)),
            ])),
    ]);
  }
}

class OrderCard extends StatelessWidget {
  const OrderCard({super.key, required this.order});
  final Order order;

  @override
  Widget build(BuildContext context) {
    final o = order;
    final label = switch (o.status) {
      OrderStatus.newOrder => 'Review',
      OrderStatus.preparing => 'Mark ready',
      OrderStatus.ready => 'Hand over',
    };
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('#${o.shortId}',
              style:
                  const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          tag(o.status.label, const Color(0xFFD8F5EC), const Color(0xFF1F8A73)),
        ]),
        Text(o.name, style: const TextStyle(color: Colors.grey)),
        const SizedBox(height: 6),
        Text(o.itemsText),
        const SizedBox(height: 6),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(o.ago, style: const TextStyle(color: Colors.grey)),
          Text('EGP ${o.total.toStringAsFixed(0)}',
              style:
                  const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        ]),
        const SizedBox(height: 10),
        bigButton(label, () {
          switch (o.status) {
            case OrderStatus.newOrder:
              Navigator.push(context,
                  MaterialPageRoute(builder: (_) => ReviewScreen(order: o)));
            case OrderStatus.preparing:
              context.read<GymCubit>().markReady(o.id).catchError((_) {
                if (context.mounted) {
                  snack(context, 'Could not update the order, try again');
                }
              });
            case OrderStatus.ready:
              Navigator.push(context,
                  MaterialPageRoute(builder: (_) => PickupScreen(order: o)));
          }
        }, c: o.status == OrderStatus.newOrder ? coral : ink),
      ]),
    );
  }
}

class ReviewScreen extends StatefulWidget {
  const ReviewScreen({super.key, required this.order});
  final Order order;
  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  int prep = 8; // local UI state (only this screen cares about it)
  // Stock check بيتجاب مرة واحدة من Firestore لما الشاشة تفتح
  late final Future<List<Map<String, dynamic>>> _stock =
      context.read<GymCubit>().stockCheck(widget.order.id);

  @override
  Widget build(BuildContext context) {
    final o = widget.order;
    return Scaffold(
      body: ListView(padding: const EdgeInsets.all(14), children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(children: [
            IconButton(
              style: IconButton.styleFrom(
                backgroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.chevron_left, color: ink),
            ),
            Expanded(
                child: Center(
                    child: Text('Order #${o.shortId}',
                        style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            color: ink)))),
            tag('new', const Color(0xFFFFE3DF), const Color(0xFFC2453A)),
          ]),
        ),
        Panel(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(o.name,
              style:
                  const TextStyle(fontWeight: FontWeight.w800, fontSize: 20)),
          const SizedBox(height: 4),
          Text('Member ID ${o.userId}',
              style: const TextStyle(color: Colors.grey)),
          const SizedBox(height: 10),
          Text(o.itemsText),
          const SizedBox(height: 10),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('Total', style: TextStyle(color: Colors.grey)),
            Text('EGP ${o.total.toStringAsFixed(0)}',
                style:
                    const TextStyle(fontWeight: FontWeight.w800, fontSize: 20)),
          ]),
        ])),
        Panel(
            child: FutureBuilder<List<Map<String, dynamic>>>(
          future: _stock,
          builder: (context, snap) {
            final rows = snap.data;
            final enough =
                rows != null && rows.every((r) => r['enough'] == true);
            return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Stock check',
                            style: TextStyle(fontWeight: FontWeight.w800)),
                        if (rows == null)
                          tag(snap.hasError ? 'Error' : 'Checking',
                              const Color(0xFFEEEEEE), Colors.grey)
                        else if (enough)
                          tag('Enough', const Color(0xFFD8F5EC),
                              const Color(0xFF1F8A73))
                        else
                          tag('Short', const Color(0xFFFFE3DF),
                              const Color(0xFFC2453A)),
                      ]),
                  const SizedBox(height: 6),
                  Text(
                    rows == null
                        ? (snap.hasError
                            ? 'Could not check stock'
                            : 'Checking stock…')
                        : rows
                            .map((r) =>
                                '${r['title']}: need ${r['needed']} · in stock ${r['available']}')
                            .join('\n'),
                    style: const TextStyle(color: Colors.grey, height: 1.7),
                  ),
                ]);
          },
        )),
        Panel(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Time to prepare', style: TextStyle(color: Colors.grey)),
          Stepper2(
            label: '$prep min',
            onMinus: () => setState(() => prep = prep > 1 ? prep - 1 : 1),
            onPlus: () => setState(() => prep++),
          ),
        ])),
        Row(children: [
          Expanded(
              flex: 3,
              child: bigButton('Reject', () async {
                final reason = await showModalBottomSheet<String>(
                  context: context,
                  isScrollControlled: true,
                  useRootNavigator: true,
                  builder: (_) => RejectSheet(order: o),
                );
                if (reason != null && context.mounted) {
                  try {
                    await context.read<GymCubit>().rejectOrder(o.id, reason);
                    if (!context.mounted) return;
                    Navigator.pop(context);
                    snack(context, '#${o.shortId} rejected');
                  } catch (_) {
                    snack(context, 'Could not reject the order, try again');
                  }
                }
              }, c: ink)),
          const SizedBox(width: 10),
          Expanded(
              flex: 8,
              child: bigButton('Accept & preset', () async {
                try {
                  await context.read<GymCubit>().acceptOrder(o.id, prep);
                  if (!context.mounted) return;
                  Navigator.pop(context);
                  snack(context, 'Accepted · $prep min');
                } catch (_) {
                  snack(context, 'Could not accept: check the stock');
                }
              })),
        ]),
      ]),
    );
  }
}

class RejectSheet extends StatefulWidget {
  const RejectSheet({super.key, required this.order});
  final Order order;
  @override
  State<RejectSheet> createState() => _RejectSheetState();
}

class _RejectSheetState extends State<RejectSheet> {
  int sel = 0;
  final _note = TextEditingController();

  List<List<String>> get reasons {
    final first = widget.order.items.isNotEmpty
        ? widget.order.items.first.title
        : 'The item';
    return [
      [
        'Item unavailable all day',
        '$first is out of stock and hidden from the menu until tomorrow.'
      ],
      [
        'Not enough stock for this order',
        'The raw materials can’t cover the quantity.'
      ],
      ['Other reason', 'Write a short note for the member.'],
    ];
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  String get _result {
    final label = reasons[sel][0];
    final note = _note.text.trim();
    return (sel == 2 && note.isNotEmpty) ? '$label: $note' : label;
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(
            16, 16, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
        child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Why are you rejecting #${widget.order.shortId}?',
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              for (var i = 0; i < reasons.length; i++)
                GestureDetector(
                  onTap: () => setState(() => sel = i),
                  child: Container(
                    width: double.infinity,
                    margin: const EdgeInsets.symmetric(vertical: 5),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: sel == i ? Colors.red : Colors.black12,
                          width: 2),
                      color: sel == i ? const Color(0xFFFFF1EF) : null,
                    ),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(reasons[i][0],
                              style:
                                  const TextStyle(fontWeight: FontWeight.w800)),
                          Text(reasons[i][1],
                              style: const TextStyle(
                                  color: Colors.grey, fontSize: 12)),
                        ]),
                  ),
                ),
              if (sel == 2)
                Padding(
                  padding: const EdgeInsets.only(top: 4, bottom: 4),
                  child: TextField(
                    controller: _note,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      hintText: 'Short note for the member',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                    flex: 4,
                    child: OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Cancel'))),
                const SizedBox(width: 10),
                Expanded(
                    flex: 7,
                    child: bigButton(
                        'Reject order', () => Navigator.pop(context, _result),
                        c: Colors.red)),
              ]),
            ]),
      );
}

class PickupScreen extends StatefulWidget {
  const PickupScreen({super.key, required this.order});
  final Order order;
  @override
  State<PickupScreen> createState() => _PickupScreenState();
}

class _PickupScreenState extends State<PickupScreen> {
  bool handed = false;

  @override
  Widget build(BuildContext context) {
    final o = widget.order;
    return Scaffold(
      body: ListView(padding: const EdgeInsets.all(14), children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(children: [
            IconButton(
              style: IconButton.styleFrom(
                backgroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.chevron_left, color: ink),
            ),
            Expanded(
                child: Center(
                    child: Text('Pickup #${o.shortId}',
                        style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            color: ink)))),
            tag('Ready', const Color(0xFFD8F5EC), const Color(0xFF1F8A73)),
          ]),
        ),
        Panel(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(o.name,
              style:
                  const TextStyle(fontWeight: FontWeight.w800, fontSize: 20)),
          const SizedBox(height: 4),
          Text('Member ID ${o.userId}',
              style: const TextStyle(color: Colors.grey)),
          const SizedBox(height: 10),
          for (final i in o.items)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(child: Text('${i.title} ×${i.quantity}')),
                    Text('EGP ${(i.price * i.quantity).toStringAsFixed(0)}',
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                  ]),
            ),
          const Divider(height: 20),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('Total', style: TextStyle(color: Colors.grey)),
            Text('EGP ${o.total.toStringAsFixed(0)}',
                style:
                    const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
          ]),
        ])),
        const Padding(
          padding: EdgeInsets.all(4),
          child: Text('BOTH SIDES CONFIRM PICKUP',
              style: TextStyle(color: Colors.grey, fontSize: 12)),
        ),
        Panel(
            child: CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('You hand it over',
              style: TextStyle(fontWeight: FontWeight.w800)),
          subtitle: const Text('Tap to confirm'),
          value: handed,
          onChanged: (v) => setState(() => handed = v ?? false),
        )),
        Panel(
            child: CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          title: Text('${o.name.split(' ').first} confirms receipt',
              style: const TextStyle(fontWeight: FontWeight.w800)),
          subtitle: const Text('Waits for member'),
          value: true,
          onChanged: null,
        )),
        const Panel(
            child: Text(
                'The order closes as Picked up only after both confirmations.',
                style: TextStyle(color: Colors.grey))),
        SizedBox(
          width: double.infinity,
          height: 54,
          child: FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: coral,
              disabledBackgroundColor: coral,
              foregroundColor: Colors.white,
              disabledForegroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: handed
                ? () async {
                    try {
                      await context.read<GymCubit>().confirmHandover(o.id);
                      if (!context.mounted) return;
                      Navigator.pop(context);
                      snack(context, 'Picked up');
                    } catch (_) {
                      snack(context, 'Could not confirm handover, try again');
                    }
                  }
                : null,
            child: const Text('Confirm handover',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          ),
        ),
      ]),
    );
  }
}

class StockScreen extends StatelessWidget {
  const StockScreen({super.key});

  // الحدود دي مني: 0 = Out، و5 أو أقل = Low. عدّليها لو عندكم حد تاني.
  static (String, Color, Color) _status(int stock) {
    if (stock <= 0) {
      return ('Out', const Color(0xFFFFE3DF), const Color(0xFFC2453A));
    }
    if (stock <= 5) {
      return ('Low', const Color(0xFFFFF3D6), const Color(0xFF9A6B00));
    }
    return ('OK', const Color(0xFFD8F5EC), const Color(0xFF1F8A73));
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<GymCubit, GymState>(
        builder: (context, s) {
          final items = s.products;
          final maxStock =
              items.fold<int>(1, (m, p) => p.stock > m ? p.stock : m);
          final low = items.where((p) => p.stock > 0 && p.stock <= 5).length;
          final out = items.where((p) => p.stock <= 0).length;
          return ListView(padding: const EdgeInsets.all(14), children: [
            Row(children: [
              Expanded(child: title('Stock')),
              if (low > 0)
                tag('$low low', const Color(0xFFFFF3D6),
                    const Color(0xFF9A6B00)),
              const SizedBox(width: 6),
              if (out > 0)
                tag('$out out', const Color(0xFFFFE3DF),
                    const Color(0xFFC2453A)),
            ]),
            if (items.isEmpty)
              const Padding(
                  padding: EdgeInsets.all(30),
                  child: Center(child: Text('Nothing here yet.'))),
            for (final p in items)
              Panel(
                  child: Column(children: [
                Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(p.name,
                          style: const TextStyle(fontWeight: FontWeight.w800)),
                      Row(children: [
                        Text('${p.stock} pcs',
                            style: const TextStyle(color: Colors.grey)),
                        const SizedBox(width: 6),
                        Builder(builder: (_) {
                          final (label, bg, fg) = _status(p.stock);
                          return tag(label, bg, fg);
                        }),
                      ]),
                    ]),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: p.stock / maxStock,
                  minHeight: 6,
                  backgroundColor: mint,
                  color: p.stock > 5 ? teal : coral,
                ),
              ])),
            const Panel(
                child: Text(
                    'Stock is deducted automatically when you accept an order.',
                    style: TextStyle(color: Colors.grey))),
          ]);
        },
      );
}

class PricesScreen extends StatelessWidget {
  const PricesScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocBuilder<GymCubit, GymState>(
        builder: (context, s) =>
            ListView(padding: const EdgeInsets.all(14), children: [
          title('Prices'),
          if (s.products.isEmpty)
            const Padding(
                padding: EdgeInsets.all(30),
                child: Center(child: Text('Nothing here yet.'))),
          for (final p in s.products)
            Panel(
                child: ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(p.name,
                  style: const TextStyle(fontWeight: FontWeight.w800)),
              trailing: Text('EGP ${p.price.round()}  ✎',
                  style: const TextStyle(fontWeight: FontWeight.w800)),
              onTap: () => showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                builder: (_) => BlocProvider.value(
                  value: context.read<GymCubit>(),
                  child: PriceSheet(product: p),
                ),
              ),
            )),
        ]),
      );
}

class PriceSheet extends StatefulWidget {
  const PriceSheet({super.key, required this.product});
  final Product product;
  @override
  State<PriceSheet> createState() => _PriceSheetState();
}

class _PriceSheetState extends State<PriceSheet> {
  late int v = widget.product.price.round(); // draft value, local until "Save"

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.product.name,
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              Stepper2(
                label: '$v EGP',
                onMinus: () => setState(() => v = v > 5 ? v - 5 : 5),
                onPlus: () => setState(() => v += 5),
              ),
              const SizedBox(height: 8),
              const Text(
                'Saved with your name; the old and new price are kept in the history.',
                style: TextStyle(color: Colors.grey, fontSize: 12),
              ),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                    flex: 4,
                    child: OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Cancel'))),
                const SizedBox(width: 10),
                Expanded(
                    flex: 7,
                    child: bigButton('Save price', () async {
                      try {
                        await context
                            .read<GymCubit>()
                            .setPrice(widget.product, v.toDouble());
                        if (!context.mounted) return;
                        snack(context, 'Price saved');
                        Navigator.pop(context);
                      } catch (_) {
                        snack(context, 'Could not save the price, try again');
                      }
                    })),
              ]),
            ]),
      );
}

class CrowdScreen extends StatefulWidget {
  const CrowdScreen({super.key});
  @override
  State<CrowdScreen> createState() => _CrowdScreenState();
}

class _CrowdScreenState extends State<CrowdScreen> {
  static const firstHour = 8, lastHour = 20; // من 8 الصبح لـ 8 بالليل
  late Future<Map<int, int>> _hourly = context.read<GymCubit>().hourlyToday();

  static String _hour12(int h) => '${h % 12 == 0 ? 12 : h % 12}';
  static String _ampm(int h) => h >= 12 ? 'PM' : 'AM';

  Widget _stat(String l, String v) => Expanded(
        child: Panel(
            child: Column(children: [
          Text(l, style: const TextStyle(color: Colors.grey, fontSize: 11)),
          Text(v,
              style:
                  const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        ])),
      );

  @override
  Widget build(BuildContext context) => BlocBuilder<GymCubit, GymState>(
        builder: (context, s) {
          final ratio =
              s.capacity == 0 ? 0.0 : (s.inside / s.capacity).clamp(0.0, 1.0);
          final label = ratio >= .75
              ? 'Crowded'
              : ratio >= .4
                  ? 'Moderate'
                  : 'Light';
          return RefreshIndicator(
            onRefresh: () async {
              setState(() => _hourly = context.read<GymCubit>().hourlyToday());
              try {
                await _hourly;
              } catch (error) {
                if (!context.mounted) return;
                snack(context, 'Could not refresh the hourly chart: $error');
              }
            },
            child: ListView(padding: const EdgeInsets.all(14), children: [
              title('Gym crowd'),
              Panel(
                  child: Center(
                      child: SizedBox(
                width: 160,
                height: 160,
                child: Stack(alignment: Alignment.center, children: [
                  SizedBox(
                    width: 160,
                    height: 160,
                    child: CircularProgressIndicator(
                        value: ratio,
                        strokeWidth: 14,
                        color: coral,
                        backgroundColor: mint),
                  ),
                  Column(mainAxisSize: MainAxisSize.min, children: [
                    Text('${(ratio * 100).round()}%',
                        style: const TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w800,
                            color: coral)),
                    Text(label, style: const TextStyle(color: Colors.grey)),
                  ]),
                ]),
              ))),
              Row(children: [
                _stat('INSIDE', '${s.inside}'),
                const SizedBox(width: 8),
                _stat('PAID', '—'),
                const SizedBox(width: 8),
                _stat('CAPACITY', '${s.capacity}'),
              ]),
              Panel(
                  child: FutureBuilder<Map<int, int>>(
                future: _hourly,
                builder: (context, snap) {
                  final data = snap.data;
                  final hours = [for (var h = firstHour; h <= lastHour; h++) h];
                  final counts = [for (final h in hours) data?[h] ?? 0];
                  final maxC = counts.fold<int>(0, (m, c) => c > m ? c : m);
                  final peakIdx = maxC == 0 ? -1 : counts.indexOf(maxC);
                  return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Today by hour',
                                  style:
                                      TextStyle(fontWeight: FontWeight.w800)),
                              if (peakIdx >= 0)
                                tag(
                                  'Peak ${_hour12(hours[peakIdx])}–${_hour12(hours[peakIdx] + 1)} ${_ampm(hours[peakIdx])}',
                                  const Color(0xFFFFE3DF),
                                  const Color(0xFFC2453A),
                                ),
                            ]),
                        const SizedBox(height: 12),
                        if (snap.hasError)
                          const Text('Could not load the hourly chart',
                              style: TextStyle(color: Colors.grey))
                        else if (data == null)
                          const SizedBox(
                              height: 110,
                              child: Center(child: CircularProgressIndicator()))
                        else ...[
                          SizedBox(
                              height: 110,
                              child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    for (var i = 0; i < hours.length; i++)
                                      Expanded(
                                          child: Container(
                                        margin: const EdgeInsets.symmetric(
                                            horizontal: 2),
                                        height: maxC == 0
                                            ? 4.0
                                            : (counts[i] / maxC * 100)
                                                .clamp(4.0, 100.0)
                                                .toDouble(),
                                        decoration: BoxDecoration(
                                          color: i == peakIdx
                                              ? coral
                                              : const Color(0xFFBFE7DC),
                                          borderRadius:
                                              BorderRadius.circular(3),
                                        ),
                                      )),
                                  ])),
                          if (maxC == 0)
                            const Padding(
                              padding: EdgeInsets.only(top: 8),
                              child: Text('No visits recorded today yet.',
                                  style: TextStyle(
                                      color: Colors.grey, fontSize: 12)),
                            ),
                        ],
                      ]);
                },
              )),
            ]),
          );
        },
      );
}
