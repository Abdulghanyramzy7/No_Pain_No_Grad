import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/services/firestore_service.dart';
import '../../../../customer_view/features/gym_bar/model/items_model.dart';
import '../../../core/view/app_theme.dart';
import '../../../core/repository/coach_bar_availability.dart';
import '../../../core/cubit/coach_bar_cubit.dart';
import '../../../core/view/widgets/coaching_widgets.dart';
import '../../../core/view/widgets/phone_mockup.dart';

class CoachBarScreen extends StatefulWidget {
  const CoachBarScreen({this.large = false, super.key});

  final bool large;

  @override
  State<CoachBarScreen> createState() => _CoachBarScreenState();
}

class _CoachBarScreenState extends State<CoachBarScreen> {
  late final CoachBarCubit _cartCubit;
  late final Stream<List<ProductModel>> _productsStream;

  @override
  void initState() {
    super.initState();
    _cartCubit = CoachBarCubit();
    _productsStream = FirestoreService().productsStream();
  }

  @override
  void dispose() {
    _cartCubit.close();
    super.dispose();
  }

  double _cartTotal(
    List<ProductModel> products,
    Map<String, int> quantities,
  ) {
    var total = 0.0;
    for (final product in products) {
      total += product.price * (quantities[product.id] ?? 0);
    }
    return total;
  }

  Future<void> _placeOrder(List<ProductModel> products) async {
    try {
      final orderId = await _cartCubit.placeOrder(products);
      if (orderId == null) return;
      if (!mounted) return;
      Navigator.of(context).pushNamed('/coach-order', arguments: orderId);
    } catch (error) {
      if (mounted) {
        showAppNotice(context, 'Unable to place the order: $error');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<CoachBarCubit>.value(
      value: _cartCubit,
      child: StreamBuilder<bool>(
        stream: coachBarAvailabilityStream(),
        initialData: true,
        builder: (context, serviceSnapshot) {
          final isActive =
              !serviceSnapshot.hasError && (serviceSnapshot.data ?? true);
          if (!isActive) {
            return PhoneMockup(
              screenId: 'coach-bar',
              title: 'Gym bar',
              large: widget.large,
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ScreenHeading('Gym bar', eyebrow: 'Coach'),
                  UiCard(child: Text('Bar service is currently unavailable.')),
                ],
              ),
            );
          }
          return StreamBuilder<List<ProductModel>>(
            stream: _productsStream,
            builder: (context, snapshot) {
              final products = snapshot.data ?? const [];
              final categories =
                  products.map((p) => p.category).toSet().toList();
              return BlocBuilder<CoachBarCubit, CoachBarCartState>(
                builder: (context, cartState) {
                  final selectedCategory = cartState.category.isEmpty
                      ? (categories.isEmpty ? '' : categories.first)
                      : cartState.category;
                  final visible = products
                      .where((p) => p.category == selectedCategory)
                      .toList();
                  return PhoneMockup(
                    screenId: 'coach-bar',
                    title: 'Gym bar',
                    large: widget.large,
                    topBar: _buildPinnedHeader(categories, selectedCategory),
                    bottomBar: cartState.itemCount > 0
                        ? _buildFixedBasket(products, isActive, cartState)
                        : null,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (snapshot.connectionState == ConnectionState.waiting)
                          const Padding(
                            padding: EdgeInsets.all(12),
                            child: Center(child: CircularProgressIndicator()),
                          ),
                        for (final product in visible)
                          _ProductCard(
                            product: product,
                            quantity: cartState.quantities[product.id] ?? 0,
                            onAdd: isActive
                                ? () => _cartCubit.changeQuantity(product, 1)
                                : null,
                            onRemove: () =>
                                _cartCubit.changeQuantity(product, -1),
                          ),
                        if (snapshot.hasError)
                          const Text(
                            'Unable to load bar products.',
                            style:
                                TextStyle(color: AppTheme.mute, fontSize: 11),
                          ),
                        if (cartState.lastOrderId != null)
                          StreamBuilder<Map<String, dynamic>?>(
                            stream: FirestoreService()
                                .orderStream(cartState.lastOrderId!),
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
                                        'Order #${cartState.lastOrderId!.substring(0, 6)} · $status',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: () =>
                                          Navigator.of(context).pushNamed(
                                        '/coach-order',
                                        arguments: cartState.lastOrderId,
                                      ),
                                      child: const Text('Track'),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                      ],
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildPinnedHeader(
    List<String> categories,
    String selectedCategory,
  ) =>
      Container(
        color: const Color(0xFFCDF1EA),
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            ScreenHeading(
              'Gym bar',
              eyebrow: 'Coach ? order for yourself',
              trailing: IconButton(
                tooltip: 'Track your orders',
                onPressed: () =>
                    Navigator.of(context).pushNamed('/coach-order'),
                icon: const Icon(Icons.receipt_long_outlined),
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final category in categories) ...[
                    ChoiceChip(
                      label: Text(category),
                      selected: selectedCategory == category,
                      onSelected: (_) => _cartCubit.selectCategory(category),
                    ),
                    const SizedBox(width: 6),
                  ],
                ],
              ),
            ),
          ],
        ),
      );

  Widget _buildFixedBasket(
    List<ProductModel> products,
    bool isActive,
    CoachBarCartState cartState,
  ) {
    final selected = products
        .where((product) => (cartState.quantities[product.id] ?? 0) > 0)
        .toList();
    return Material(
      color: Colors.white,
      elevation: 10,
      child: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppTheme.line)),
        ),
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const Icon(Icons.shopping_basket_outlined,
                    color: AppTheme.teal, size: 18),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    'Basket · ${cartState.itemCount} ${cartState.itemCount == 1 ? 'item' : 'items'}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                Text(
                  'EGP ${_cartTotal(products, cartState.quantities).toStringAsFixed(2)}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
            ),
            if (selected.isNotEmpty)
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 76),
                child: ListView(
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,
                  children: [
                    for (final product in selected)
                      SizedBox(
                        height: 34,
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(product.productTitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 11)),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                              onPressed: () =>
                                  _cartCubit.changeQuantity(product, -1),
                              icon: const Icon(Icons.remove_circle_outline,
                                  size: 17),
                            ),
                            Text('${cartState.quantities[product.id]}',
                                style: const TextStyle(fontSize: 11)),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                              onPressed: () =>
                                  _cartCubit.changeQuantity(product, 1),
                              icon: const Icon(Icons.add_circle_outline,
                                  size: 17),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              )
            else
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 4),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Your basket is empty',
                      style: TextStyle(color: AppTheme.mute, fontSize: 11)),
                ),
              ),
            PrimaryButton(
              label: cartState.isPlacingOrder
                  ? 'Placing order...'
                  : 'Reserve · EGP ${_cartTotal(products, cartState.quantities).toStringAsFixed(2)}',
              icon: Icons.shopping_bag_outlined,
              onPressed: isActive &&
                      !cartState.isPlacingOrder &&
                      cartState.itemCount > 0
                  ? () => _placeOrder(products)
                  : null,
            ),
          ],
        ),
      ),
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
