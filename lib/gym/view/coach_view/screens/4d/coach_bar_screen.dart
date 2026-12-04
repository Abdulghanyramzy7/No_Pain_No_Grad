import 'package:flutter/material.dart';

import '../../../../core/services/firestore_service.dart';
import '../../../customer_view/gym_bar/model/items_model.dart';
import '../../../customer_view/log_in/auth_hive_helper.dart';
import '../../app/app_theme.dart';
import '../../widgets/coaching_widgets.dart';
import '../../widgets/phone_mockup.dart';

class CoachBarScreen extends StatefulWidget {
  const CoachBarScreen({this.large = false, super.key});

  final bool large;

  @override
  State<CoachBarScreen> createState() => _CoachBarScreenState();
}

class _CoachBarScreenState extends State<CoachBarScreen> {
  final _cart = <String, int>{};
  String _category = '';
  bool _placing = false;
  String? _lastOrderId;
  late final Future<bool?> _barServiceFuture;
  late final Stream<List<ProductModel>> _productsStream;

  @override
  void initState() {
    super.initState();
    _barServiceFuture = FirestoreService().getBarService();
    _productsStream = FirestoreService().productsStream();
  }

  int get _cartCount => _cart.values.fold(0, (a, b) => a + b);

  double _cartTotal(List<ProductModel> products) {
    var total = 0.0;
    for (final product in products) {
      total += product.price * (_cart[product.id] ?? 0);
    }
    return total;
  }

  Future<void> _placeOrder(List<ProductModel> products) async {
    if (_placing || _cart.isEmpty) {
      showAppNotice(context, 'Add a product to your basket first');
      return;
    }
    setState(() => _placing = true);
    final items = products
        .where((product) => (_cart[product.id] ?? 0) > 0)
        .map(
          (product) => {
            'productId': product.id,
            'title': product.productTitle,
            'price': product.price,
            'quantity': _cart[product.id],
          },
        )
        .toList();
    try {
      final profile = await FirestoreService().getUserById(
        AuthHiveHelper.memberId,
      );
      final name = (profile?['name'] ?? AuthHiveHelper.memberId).toString();
      final orderId = await FirestoreService().createOrder(
        userId: AuthHiveHelper.memberId,
        userName: name,
        items: items,
        total: _cartTotal(products),
      );
      if (!mounted) return;
      setState(() {
        _cart.clear();
        _lastOrderId = orderId;
      });
      Navigator.of(context).pushNamed('/coach-order', arguments: orderId);
    } catch (error) {
      if (mounted) {
        showAppNotice(context, 'Unable to place the order: $error');
      }
    } finally {
      if (mounted) setState(() => _placing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool?>(
      future: _barServiceFuture,
      builder: (context, serviceSnapshot) {
        final isActive = serviceSnapshot.data == true;
        return StreamBuilder<List<ProductModel>>(
          stream: _productsStream,
          builder: (context, snapshot) {
            final products = snapshot.data ?? const [];
            final categories = products.map((p) => p.category).toSet().toList();
            if (_category.isEmpty && categories.isNotEmpty) {
              _category = categories.first;
            }
            final visible =
                products.where((p) => p.category == _category).toList();
            return PhoneMockup(
              screenId: 'coach-bar',
              title: 'Gym bar',
              large: widget.large,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ScreenHeading(
                    'Gym bar',
                    eyebrow: 'Coach · order for yourself',
                    trailing: IconButton(
                      tooltip: 'Track order',
                      onPressed: _lastOrderId == null
                          ? null
                          : () => Navigator.of(context).pushNamed(
                                '/coach-order',
                                arguments: _lastOrderId,
                              ),
                      icon: const Icon(Icons.receipt_long_outlined),
                    ),
                  ),
                  if (serviceSnapshot.hasError)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 8),
                      child: Text(
                        'Unable to check Bar service availability.',
                        style: TextStyle(color: AppTheme.mute, fontSize: 10),
                      ),
                    )
                  else if (serviceSnapshot.connectionState ==
                      ConnectionState.waiting)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 8),
                      child: LinearProgressIndicator(),
                    )
                  else if (!isActive)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 8),
                      child: StatusPill('BAR UNAVAILABLE'),
                    ),
                  if (snapshot.connectionState == ConnectionState.waiting)
                    const Padding(
                      padding: EdgeInsets.all(12),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final category in categories) ...[
                          ChoiceChip(
                            label: Text(category),
                            selected: _category == category,
                            onSelected: (_) =>
                                setState(() => _category = category),
                          ),
                          const SizedBox(width: 6),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  for (final product in visible)
                    _ProductCard(
                      product: product,
                      quantity: _cart[product.id] ?? 0,
                      onAdd: isActive
                          ? () => setState(
                                () => _cart[product.id] =
                                    (_cart[product.id] ?? 0) + 1,
                              )
                          : null,
                      onRemove: () => setState(() {
                        final quantity = (_cart[product.id] ?? 0) - 1;
                        if (quantity <= 0) {
                          _cart.remove(product.id);
                        } else {
                          _cart[product.id] = quantity;
                        }
                      }),
                    ),
                  if (snapshot.hasError)
                    const Text(
                      'Unable to load bar products.',
                      style: TextStyle(color: AppTheme.mute, fontSize: 11),
                    ),
                  if (_lastOrderId != null)
                    StreamBuilder<Map<String, dynamic>?>(
                      stream: FirestoreService().orderStream(_lastOrderId!),
                      builder: (context, orderSnapshot) {
                        final status =
                            (orderSnapshot.data?['status'] ?? 'placed')
                                .toString();
                        return UiCard(
                          padding: const EdgeInsets.all(11),
                          margin: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.local_cafe_outlined,
                                color: AppTheme.teal,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Order #${_lastOrderId!.substring(0, 6)} · $status',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              TextButton(
                                onPressed: () => Navigator.of(context)
                                    .pushNamed(
                                      '/coach-order',
                                      arguments: _lastOrderId,
                                    ),
                                child: const Text('Track'),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  const SizedBox(height: 4),
                  PrimaryButton(
                    label: _placing
                        ? 'Placing order...'
                        : _cartCount == 0
                            ? 'Your basket is empty'
                            : '$_cartCount ${_cartCount == 1 ? 'item' : 'items'}  ·  Reserve · EGP ${_cartTotal(products).toStringAsFixed(2)}',
                    icon: Icons.shopping_bag_outlined,
                    onPressed: isActive && !_placing
                        ? () => _placeOrder(products)
                        : null,
                  ),
                  if (serviceSnapshot.data == null &&
                      serviceSnapshot.connectionState !=
                          ConnectionState.waiting &&
                      !serviceSnapshot.hasError)
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Text(
                        'Bar service is not configured. Ordering is disabled.',
                        style: TextStyle(color: AppTheme.mute, fontSize: 10),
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
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({
    required this.product,
    required this.quantity,
    required this.onAdd,
    required this.onRemove,
  });

  final ProductModel product;
  final int quantity;
  final VoidCallback? onAdd;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) => UiCard(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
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
              child: Text(
                _productEmoji(product.category),
                style: const TextStyle(fontSize: 22),
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.productTitle,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    product.description,
                    style: const TextStyle(color: AppTheme.mute, fontSize: 10),
                  ),
                  Text(
                    'EGP ${product.price.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            if (!product.isReadyForSale)
              const StatusPill('OUT TODAY')
            else if (quantity == 0)
              IconButton(
                tooltip: 'Add ${product.productTitle}',
                onPressed: onAdd,
                icon: const Icon(Icons.add_circle, color: AppTheme.coral),
              )
            else
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: onRemove,
                    icon: const Icon(Icons.remove_circle_outline, size: 18),
                  ),
                  Text(
                    '$quantity',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: onAdd,
                    icon: const Icon(
                      Icons.add_circle,
                      size: 18,
                      color: AppTheme.coral,
                    ),
                  ),
                ],
              ),
          ],
        ),
      );

  String _productEmoji(String category) {
    switch (category.toLowerCase()) {
      case 'shakes':
        return '🥤';
      case 'meals':
        return '🥗';
      case 'supplements':
        return '💪';
      default:
        return '☕';
    }
  }
}
