import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:no_pain_no_grad/gym/view/barworker_view/cubit/cubit.dart';
import 'package:no_pain_no_grad/gym/view/barworker_view/cubit/state.dart';
import 'package:no_pain_no_grad/gym/view/barworker_view/widget.dart';

import 'models.dart';



class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int i = 0;
  
  final Widget _ordersTab = Navigator(
    onGenerateRoute: (_) => MaterialPageRoute(builder: (_) => const OrdersScreen()),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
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
            NavigationDestination(icon: Icon(Icons.receipt_long), label: 'Orders'),
            NavigationDestination(icon: Icon(Icons.inventory_2), label: 'Stock'),
            NavigationDestination(icon: Icon(Icons.sell), label: 'Prices'),
            NavigationDestination(icon: Icon(Icons.groups), label: 'Crowd'),
          ],
        ),
      );
}



class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<GymCubit, GymState>(
      builder: (context, s) => ListView(padding: const EdgeInsets.all(14), children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 4, 12),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('Orders', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: ink)),
            IconButton(
              style: IconButton.styleFrom(backgroundColor: Colors.white),
              onPressed: () => context.read<GymCubit>().setByMember(!s.byMember),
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
          onSelectionChanged: (v) => context.read<GymCubit>().setByMember(v.first),
        ),
        const SizedBox(height: 12),
        if (s.byMember) const MembersView() else AllOrdersView(state: s),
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
    return Column(children: [
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('LIVE FLOOR', style: TextStyle(color: Colors.grey, fontSize: 12)),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('77 people inside', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            tag('Packed', const Color(0xFFFFE3DF), const Color(0xFFC2453A)),
          ]),
          const SizedBox(height: 8),
          const LinearProgressIndicator(value: .77, color: coral, backgroundColor: mint, minHeight: 8),
        ]),
      ),
      SizedBox(
        width: double.infinity,
        child: SegmentedButton<OrderStatus>(
          segments: [
            for (final t in OrderStatus.values)
              ButtonSegment(value: t, label: Text('${t.capitalized} ${state.count(t)}')),
          ],
          selected: {state.tab},
          showSelectedIcon: false,
          style: segStyle,
          onSelectionChanged: (v) => context.read<GymCubit>().setTab(v.first),
        ),
      ),
      const SizedBox(height: 12),
      if (list.isEmpty)
        const Padding(padding: EdgeInsets.all(30), child: Center(child: Text('Nothing here yet.'))),
      for (final o in list) OrderCard(order: o),
    ]);
  }
}

class MembersView extends StatelessWidget {
  const MembersView({super.key});

  @override
  Widget build(BuildContext context) {
    const rows = [
      ['Ahmed Mohamed', '3 orders', 'EGP 520'],
      ['Sara Hassan', '2 orders', 'EGP 240'],
      ['Mona Adel', '2 orders', 'EGP 190'],
      ['Youssef Nabil', '1 orders', 'EGP 150'],
    ];
    Widget stat(String l, String v) => Expanded(
          child: Panel(child: Column(children: [
            Text(l, style: const TextStyle(color: Colors.grey, fontSize: 12)),
            Text(v, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          ])),
        );
    return Column(children: [
      Row(children: [
        stat('MEMBERS', '9'), const SizedBox(width: 8),
        stat('ORDERS', '14'), const SizedBox(width: 8),
        stat('TOTAL', '1,340'),
      ]),
      for (final r in rows)
        Panel(child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(r[0], style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            Text(r[1], style: const TextStyle(color: Colors.grey)),
          ]),
          Text(r[2], style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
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
          Text('#${o.id}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          tag(o.status.label, const Color(0xFFD8F5EC), const Color(0xFF1F8A73)),
        ]),
        Text(o.name, style: const TextStyle(color: Colors.grey)),
        const SizedBox(height: 6),
        Text(o.items),
        const SizedBox(height: 6),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(o.ago, style: const TextStyle(color: Colors.grey)),
          Text('EGP ${o.total}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        ]),
        const SizedBox(height: 10),
        bigButton(label, () {
          switch (o.status) {
            case OrderStatus.newOrder:
              Navigator.push(context, MaterialPageRoute(builder: (_) => ReviewScreen(order: o)));
            case OrderStatus.preparing:
              context.read<GymCubit>().markReady(o.id);
            case OrderStatus.ready:
              Navigator.push(context, MaterialPageRoute(builder: (_) => PickupScreen(order: o)));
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
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.chevron_left, color: ink),
            ),
            Expanded(child: Center(child: Text('Order #${o.id}', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: ink)))),
            tag('new', const Color(0xFFFFE3DF), const Color(0xFFC2453A)),
          ]),
        ),
        Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(o.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 20)),
          const SizedBox(height: 4),
          const Text('Member ID 20206', style: TextStyle(color: Colors.grey)),
          const SizedBox(height: 10),
          Text(o.items),
          const SizedBox(height: 10),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('Total', style: TextStyle(color: Colors.grey)),
            Text('EGP ${o.total}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 20)),
          ]),
        ])),
        Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('Stock check', style: TextStyle(fontWeight: FontWeight.w800)),
            tag('Enough', const Color(0xFFD8F5EC), const Color(0xFF1F8A73)),
          ]),
          const SizedBox(height: 6),
          const Text(
            'Whey protein 80 g of 9.2 kg\nMilk 300 ml of 18 L\nChicken breast 600 g of 1.1 kg\nRice 300 g of 9 kg',
            style: TextStyle(color: Colors.grey, height: 1.7),
          ),
        ])),
        Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Time to prepare', style: TextStyle(color: Colors.grey)),
          Stepper2(
            label: '$prep min',
            onMinus: () => setState(() => prep = prep > 1 ? prep - 1 : 1),
            onPlus: () => setState(() => prep++),
          ),
        ])),
        Row(children: [
          Expanded(flex: 3, child: bigButton('Reject', () async {
            final rejected = await showModalBottomSheet<bool>(
              context: context,
              isScrollControlled: true,
              useRootNavigator: true,
              builder: (_) => RejectSheet(order: o),
            );
            if (rejected == true && context.mounted) {
              context.read<GymCubit>().removeOrder(o.id);
              Navigator.pop(context);
              snack(context, '#${o.id} rejected · member notified');
            }
          }, c: ink)),
          const SizedBox(width: 10),
          Expanded(flex: 8, child: bigButton('Accept & preset', () {
            context.read<GymCubit>().setStatus(o.id, OrderStatus.preparing);
            Navigator.pop(context);
            snack(context, 'Accepted · $prep min');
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
  static const reasons = [
    ['Item unavailable all day', 'The item is hidden from the menu until tomorrow.'],
    ['Not enough stock for this order', 'The raw materials can’t cover the quantity.'],
    ['Other reason', 'Write a short note for the member.'],
  ];

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Why are you rejecting #${widget.order.id}?', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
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
                  border: Border.all(color: sel == i ? Colors.red : Colors.black12, width: 2),
                  color: sel == i ? const Color(0xFFFFF1EF) : null,
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(reasons[i][0], style: const TextStyle(fontWeight: FontWeight.w800)),
                  Text(reasons[i][1], style: const TextStyle(color: Colors.grey, fontSize: 12)),
                ]),
              ),
            ),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(flex: 4, child: OutlinedButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel'))),
            const SizedBox(width: 10),
            Expanded(flex: 7, child: bigButton('Reject order', () => Navigator.pop(context, true), c: Colors.red)),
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
      appBar: AppBar(title: Text('Order #${o.id}')),
      body: ListView(padding: const EdgeInsets.all(14), children: [
        Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(o.name, style: const TextStyle(fontWeight: FontWeight.w800)),
          Text('${o.items} · EGP ${o.total}'),
        ])),
        const Padding(
          padding: EdgeInsets.all(4),
          child: Text('BOTH SIDES CONFIRM PICKUP', style: TextStyle(color: Colors.grey, fontSize: 12)),
        ),
        Panel(child: CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('You hand it over', style: TextStyle(fontWeight: FontWeight.w800)),
          subtitle: const Text('Tap to confirm'),
          value: handed,
          onChanged: (v) => setState(() => handed = v ?? false),
        )),
        Panel(child: CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          title: Text('${o.name.split(' ').first} confirms receipt', style: const TextStyle(fontWeight: FontWeight.w800)),
          subtitle: const Text('Waits for member'),
          value: true,
          onChanged: null,
        )),
        const Panel(child: Text('The order closes as Picked up only after both confirmations.', style: TextStyle(color: Colors.grey))),
        bigButton('Confirm handover', handed
            ? () {
                context.read<GymCubit>().removeOrder(o.id);
                Navigator.pop(context);
                snack(context, 'Picked up');
              }
            : null),
      ]),
    );
  }
}



class StockScreen extends StatelessWidget {
  const StockScreen({super.key});
  static const items = [
    ['Whey protein', '9.2 kg', .8, 'Low'], ['Milk', '18 L', .7, 'OK'], ['Bananas', '34 pcs', .55, 'OK'],
    ['Oats', '3.1 kg', .3, 'OK'], ['Chicken breast', '1.1 kg', .12, 'Out soon'], ['Rice', '9 kg', .6, 'OK'],
    ['Peanut butter', '1.2 kg', .25, 'Low'], ['Protein bars', '0', 0.0, 'Out'],
  ];

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(14), children: [
        title('Stock'),
        for (final r in items)
          Panel(child: Column(children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text(r[0] as String, style: const TextStyle(fontWeight: FontWeight.w800)),
              Text('${r[1]}  ·  ${r[3]}', style: const TextStyle(color: Colors.grey)),
            ]),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: r[2] as double,
              minHeight: 6,
              backgroundColor: mint,
              color: r[3] == 'OK' ? teal : coral,
            ),
          ])),
        const Panel(child: Text('Stock is deducted automatically when you accept an order.', style: TextStyle(color: Colors.grey))),
      ]);
}


class PricesScreen extends StatelessWidget {
  const PricesScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocBuilder<GymCubit, GymState>(
        builder: (context, s) => ListView(padding: const EdgeInsets.all(14), children: [
          title('Prices'),
          for (final p in s.products)
            Panel(child: ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text(p.sub),
              trailing: Text('EGP ${p.price}  ✎', style: const TextStyle(fontWeight: FontWeight.w800)),
              onTap: () => showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                builder: (_) => PriceSheet(product: p),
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
  late int v = widget.product.price; // draft value, local until "Save"

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(widget.product.name, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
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
            Expanded(flex: 4, child: OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel'))),
            const SizedBox(width: 10),
            Expanded(flex: 7, child: bigButton('Save price', () {
              context.read<GymCubit>().setPrice(widget.product.name, v);
              Navigator.pop(context);
            })),
          ]),
        ]),
      );
}


class CrowdScreen extends StatelessWidget {
  const CrowdScreen({super.key});
  static const hours = [8, 12, 18, 30, 45, 40, 35, 38, 52, 70, 90, 77, 60];

  Widget _stat(String l, String v) => Expanded(
        child: Panel(child: Column(children: [
          Text(l, style: const TextStyle(color: Colors.grey, fontSize: 11)),
          Text(v, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        ])),
      );

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(14), children: [
        title('Gym crowd'),
        Panel(child: Center(child: SizedBox(
          width: 160, height: 160,
          child: Stack(alignment: Alignment.center, children: [
            const SizedBox(
              width: 160, height: 160,
              child: CircularProgressIndicator(value: .77, strokeWidth: 14, color: coral, backgroundColor: mint),
            ),
            const Column(mainAxisSize: MainAxisSize.min, children: [
              Text('77%', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: coral)),
              Text('Crowded', style: TextStyle(color: Colors.grey)),
            ]),
          ]),
        ))),
        Row(children: [
          _stat('INSIDE', '77'), const SizedBox(width: 8),
          _stat('PAID', '23'), const SizedBox(width: 8),
          _stat('CAPACITY', '100'),
        ]),
        Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Today by hour', style: TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          SizedBox(height: 110, child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            for (var i = 0; i < hours.length; i++)
              Expanded(child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 2),
                height: hours[i].toDouble(),
                decoration: BoxDecoration(
                  color: i == 10 ? coral : const Color(0xFFBFE7DC),
                  borderRadius: BorderRadius.circular(3),
                ),
              )),
          ])),
        ])),
      ]);
}
