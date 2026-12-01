import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';
import '../../providers/auth_viewmodel.dart';
import '../../providers/cart_viewmodel.dart';
import '../../providers/orders_viewmodel.dart';
import '../../services/app_repository.dart';

// ----------------------------------------------------------- 10 Cart
class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartViewModel>();
    final store = cart.store;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: CircleBack(),
                  ),
                  const SizedBox(height: 14),
                  const ScreenTitle('Your cart'),
                  const SizedBox(height: 14),
                  if (cart.isEmpty || store == null) ...[
                    const SizedBox(height: 60),
                    const Icon(
                      Icons.shopping_bag_outlined,
                      size: 54,
                      color: AppColors.line,
                    ),
                    const SizedBox(height: 10),
                    const Center(
                      child: Text(
                        'Your cart is empty.',
                        style: TextStyle(color: AppColors.muted),
                      ),
                    ),
                    const SizedBox(height: 16),
                    AppButton(
                      'Browse karenderyas',
                      onPressed: () => context.go('/browse'),
                    ),
                  ] else ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.ubeLight,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.storefront_outlined,
                            color: AppColors.ube,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  store.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13,
                                  ),
                                ),
                                Text(
                                  'Pickup only · Order until ${store.cutoffLabel}',
                                  style: const TextStyle(
                                    color: AppColors.muted,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    for (final line in cart.lines)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: AppCard(
                          onTap: () =>
                              context.push('/item/${store.id}/${line.item.id}'),
                          child: Row(
                            children: [
                              const FoodIcon(size: 54),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      line.item.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    Text(
                                      '${peso(line.item.price)} each',
                                      style: const TextStyle(
                                        color: AppColors.muted,
                                        fontSize: 11,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    QtyStepper(
                                      qty: line.qty,
                                      max: line.item.left,
                                      onChanged: (v) =>
                                          cart.setQty(line.item, v),
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    peso(line.total),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  InkWell(
                                    onTap: () => cart.remove(line.item),
                                    child: const Icon(
                                      Icons.delete_outline,
                                      color: AppColors.muted,
                                      size: 20,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    const SizedBox(height: 4),
                    const Text(
                      'Note for the karenderya (optional)',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.muted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: TextEditingController(text: cart.note),
                      onChanged: cart.setNote,
                      decoration: const InputDecoration(
                        hintText: 'e.g., less sauce, please',
                      ),
                    ),
                    const SizedBox(height: 14),
                    AppCard(
                      child: Column(
                        children: [
                          _row('Items (${cart.count})', peso(cart.total)),
                          const SizedBox(height: 6),
                          _row('Payment', 'Choose at checkout'),
                          const Divider(height: 22),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Total',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 16,
                                ),
                              ),
                              Text(
                                peso(cart.total),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 22,
                                  color: AppColors.ube,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (!cart.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                child: Column(
                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.info_outline,
                          size: 14,
                          color: AppColors.muted,
                        ),
                        SizedBox(width: 6),
                        Text(
                          'Stock is checked again when you place the reservation.',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    AppButton(
                      'Continue to checkout',
                      onPressed: () => context.push('/checkout'),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _row(String a, String b) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(a, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
      Text(
        b,
        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
      ),
    ],
  );
}

// ------------------------------------------------------- 11 Checkout
class CheckoutScreen extends StatelessWidget {
  const CheckoutScreen({super.key});

  Future<void> _place(BuildContext context) async {
    final cart = context.read<CartViewModel>();
    try {
      final order = await cart.placeOrder();
      if (!context.mounted) return;
      if (order.paymentMethod.isOnline) {
        context.push('/payment/${order.id}');
      } else {
        context.go('/placed/${order.id}');
      }
    } on StockException catch (e) {
      if (context.mounted) await showStockChangedDialog(context, e.names); // 27
    } on CutoffException {
      if (context.mounted) {
        snack(context, 'Ordering for this menu is closed. Try another day.');
      }
    } on AuthenticationRequiredException {
      if (context.mounted) {
        snack(context, 'Sign in before placing an order.');
        context.go('/login');
      }
    } on OfflineException {
      if (context.mounted) context.push('/offline'); // 29
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartViewModel>();
    final store = cart.store;
    if (store == null) {
      return Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const CircleBack(),
                const Spacer(),
                const Center(child: Text('Your cart is empty.')),
                const Spacer(),
                AppButton(
                  'Browse karenderyas',
                  onPressed: () => context.go('/browse'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final pay = cart.payment;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const CircleBack(fallback: '/cart'),
                      const Pill(
                        'Step 2 of 2',
                        bg: AppColors.ubeLight,
                        fg: AppColors.ube,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const ScreenTitle('Checkout'),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      for (var i = 0; i < 2; i++)
                        Expanded(
                          child: Container(
                            height: 4,
                            margin: EdgeInsets.only(right: i == 0 ? 6 : 0),
                            decoration: BoxDecoration(
                              color: AppColors.ube,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  AppCard(
                    child: Row(
                      children: [
                        const CircleAvatar(
                          backgroundColor: AppColors.ubeLight,
                          child: Icon(
                            Icons.location_on_outlined,
                            color: AppColors.ube,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'PICKUP AT',
                                style: TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.muted,
                                ),
                              ),
                              Text(
                                store.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const Text(
                                'Show your order number at the counter',
                                style: TextStyle(
                                  color: AppColors.muted,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'PICKUP TIME',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: AppColors.muted,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final t in CartViewModel.pickupSlots)
                        ChoiceChip(
                          label: Text(t),
                          selected: cart.pickupTime == t,
                          showCheckmark: false,
                          selectedColor: AppColors.ube,
                          backgroundColor: Colors.white,
                          side: BorderSide(
                            color: cart.pickupTime == t
                                ? AppColors.ube
                                : AppColors.line,
                          ),
                          labelStyle: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                            color: cart.pickupTime == t
                                ? Colors.white
                                : AppColors.ink,
                          ),
                          onSelected: (_) => cart.setPickup(t),
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'PAYMENT METHOD',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: AppColors.muted,
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (final m in cart.availableMethods)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _PaymentTile(
                        method: m,
                        selected: pay == m,
                        onTap: () => cart.setPayment(m),
                      ),
                    ),
                  if (pay.isOnline)
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.greenSoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.check, size: 16, color: AppColors.green),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Paid orders skip the cashier. Just show your order number and collect your meal.',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.green,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 14),
                  AppCard(
                    child: Column(
                      children: [
                        _row('Items (${cart.count})', peso(cart.total)),
                        const SizedBox(height: 6),
                        _row('Pickup time', cart.pickupTime),
                        const Divider(height: 22),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Total',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                              ),
                            ),
                            Text(
                              peso(cart.total),
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 22,
                                color: AppColors.ube,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
              child: Column(
                children: [
                  if (pay.isOnline)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 8),
                      child: Text(
                        'You will be taken to a secure payment page.',
                        style: TextStyle(fontSize: 11, color: AppColors.muted),
                      ),
                    ),
                  AppButton(cart.buttonLabel, onPressed: () => _place(context)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(String a, String b) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(a, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
      Text(
        b,
        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
      ),
    ],
  );
}

class _PaymentTile extends StatelessWidget {
  const _PaymentTile({
    required this.method,
    required this.selected,
    required this.onTap,
  });
  final PaymentMethod method;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final online = method.isOnline;
    return AppCard(
      onTap: onTap,
      border: Border.all(
        color: selected ? AppColors.ube : Colors.transparent,
        width: 1.5,
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: AppColors.ubeLight,
            child: Text(
              switch (method) {
                PaymentMethod.gcash => 'G',
                PaymentMethod.maya => 'M',
                PaymentMethod.cash => '₱',
              },
              style: const TextStyle(
                color: AppColors.ube,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      method.label,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    if (online) ...[
                      const SizedBox(width: 6),
                      const Pill(
                        'ONLINE',
                        bg: AppColors.ubeLight,
                        fg: AppColors.ube,
                      ),
                    ],
                  ],
                ),
                Text(
                  online
                      ? 'Pay now online · faster pickup'
                      : 'Pay at the counter',
                  style: const TextStyle(color: AppColors.muted, fontSize: 11),
                ),
              ],
            ),
          ),
          Icon(
            selected ? Icons.radio_button_checked : Icons.radio_button_off,
            color: selected ? AppColors.ube : AppColors.line,
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------- 12 Online payment
/// Mock of the payment gateway page. Replace the body with a WebView
/// (webview_flutter) that opens the Dragonpay URL when you integrate it.
class PaymentScreen extends StatelessWidget {
  const PaymentScreen({super.key, required this.orderId});
  final String orderId;

  void _cancel(BuildContext context, Order order) {
    final cart = context.read<CartViewModel>();
    final orders = context.read<OrdersViewModel>();
    final messenger = ScaffoldMessenger.of(context);
    cart.reorder(order); // keep the cart so the customer can try again
    orders.cancel(order); // returns the portions to stock
    context.pop();
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Payment cancelled. Try again or choose cash on pickup.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final orders = context.watch<OrdersViewModel>();
    final order = orders.byId(orderId);
    if (order == null) {
      return const Scaffold(body: Center(child: Text('Order not found')));
    }
    final channel = order.paymentMethod.label;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => _cancel(context, order),
                    icon: const Icon(Icons.close),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.line),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.lock_outline,
                          size: 14,
                          color: AppColors.green,
                        ),
                        SizedBox(width: 6),
                        Text(
                          'Secure payment page',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  const SizedBox(width: 48),
                ],
              ),
              const Text(
                'Payment gateway',
                style: TextStyle(fontSize: 11, color: AppColors.muted),
              ),
              const SizedBox(height: 24),
              AppCard(
                padding: const EdgeInsets.all(22),
                child: Column(
                  children: [
                    const Text(
                      'Pay to Kalenderya',
                      style: TextStyle(color: AppColors.muted, fontSize: 13),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '₱${order.total}.00',
                      style: const TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ube,
                      ),
                    ),
                    const Divider(height: 30),
                    _line('Reference', order.orderNumber),
                    const SizedBox(height: 8),
                    _line('Channel', order.paymentMethod.shortLabel),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'You will approve this payment in your e-wallet.',
                style: TextStyle(fontSize: 12, color: AppColors.muted),
              ),
              const Spacer(),
              AppButton(
                'Continue to $channel',
                onPressed: () {
                  orders.payNow(order);
                  context.go('/placed/${order.id}');
                },
              ),
              const SizedBox(height: 10),
              AppButton(
                'Cancel payment',
                style: BtnStyle.outlined,
                onPressed: () => _cancel(context, order),
              ),
              const SizedBox(height: 10),
              const Text(
                'Your wallet details are never shared with Kalenderya.',
                style: TextStyle(fontSize: 11, color: AppColors.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _line(String a, String b) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(a, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
      Text(b, style: const TextStyle(fontWeight: FontWeight.w800)),
    ],
  );
}

// ------------------------------------------------ 13 Reservation placed
class ReservationPlacedScreen extends StatelessWidget {
  const ReservationPlacedScreen({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context) {
    final order = context.watch<OrdersViewModel>().byId(orderId);
    if (order == null) {
      return const Scaffold(body: Center(child: Text('Order not found')));
    }
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              Container(
                width: 92,
                height: 92,
                decoration: const BoxDecoration(
                  color: AppColors.greenSoft,
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: CircleAvatar(
                    radius: 34,
                    backgroundColor: AppColors.green,
                    child: Icon(Icons.check, color: Colors.white, size: 38),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Reservation placed!',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              const Text(
                'Show this number at pickup',
                style: TextStyle(color: AppColors.muted, fontSize: 13),
              ),
              const SizedBox(height: 22),
              AppCard(
                padding: const EdgeInsets.all(22),
                child: Column(
                  children: [
                    const Text(
                      'ORDER NUMBER',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: AppColors.muted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      order.orderNumber,
                      style: const TextStyle(
                        fontSize: 38,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ube,
                      ),
                    ),
                    const Divider(height: 28),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Pickup time',
                          style: TextStyle(color: AppColors.muted),
                        ),
                        Text(
                          order.pickupTime,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Payment',
                          style: TextStyle(color: AppColors.muted),
                        ),
                        PayTag(order),
                      ],
                    ),
                  ],
                ),
              ),
              const Spacer(),
              AppButton(
                'Track my order',
                onPressed: () => context.go('/track/${order.id}'),
              ),
              const SizedBox(height: 10),
              AppButton(
                'Back to home',
                style: BtnStyle.outlined,
                onPressed: () => context.go('/home'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------ 14 My orders
class MyOrdersScreen extends StatefulWidget {
  const MyOrdersScreen({super.key});

  @override
  State<MyOrdersScreen> createState() => _MyOrdersScreenState();
}

class _MyOrdersScreenState extends State<MyOrdersScreen> {
  bool _history = false;

  Widget _seg(String label, bool selected, VoidCallback onTap) => Expanded(
    child: GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 11),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.ube : Colors.transparent,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 13,
            color: selected ? Colors.white : AppColors.muted,
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<OrdersViewModel>();
    final list = _history ? vm.history : vm.active;

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(24, 16, 24, 12),
              child: ScreenTitle('My orders'),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppColors.ubeLight,
                  borderRadius: BorderRadius.circular(26),
                ),
                child: Row(
                  children: [
                    _seg(
                      'Active',
                      !_history,
                      () => setState(() => _history = false),
                    ),
                    _seg(
                      'History',
                      _history,
                      () => setState(() => _history = true),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: list.isEmpty
                  ? Center(
                      child: Text(
                        _history ? 'No past orders yet.' : 'No active orders.',
                        style: const TextStyle(color: AppColors.muted),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                      itemCount: list.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 10),
                      itemBuilder: (_, i) =>
                          _OrderCard(order: list[i], history: _history),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order, required this.history});
  final Order order;
  final bool history;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: () => context.push('/track/${order.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '#${order.orderNumber}',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
              StatusPill(order.status),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            order.storeName,
            style: const TextStyle(color: AppColors.muted, fontSize: 12),
          ),
          const SizedBox(height: 6),
          Text(order.itemsSummary, style: const TextStyle(fontSize: 13)),
          const Divider(height: 22),
          Row(
            children: [
              const Icon(Icons.access_time, size: 14, color: AppColors.ube),
              const SizedBox(width: 4),
              Text(
                'Pickup ${order.pickupTime}',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                  color: AppColors.ube,
                ),
              ),
              const Spacer(),
              if (history)
                TextButton.icon(
                  onPressed: () {
                    context.read<CartViewModel>().reorder(order);
                    context.push('/cart');
                  },
                  icon: const Icon(Icons.replay, size: 16),
                  label: const Text('Reorder'),
                )
              else
                PayTag(order),
            ],
          ),
        ],
      ),
    );
  }
}

// -------------------------------------------------- 15 Order tracking
class OrderTrackingScreen extends StatelessWidget {
  const OrderTrackingScreen({super.key, required this.orderId});
  final String orderId;

  static const _steps = [
    ('Pending', 'Order sent'),
    ('Confirmed', 'Accepted by the karenderya'),
    ('Preparing', 'Being cooked'),
    ('Ready for pickup', 'Collect at the counter'),
    ('Completed', 'Enjoy your meal'),
  ];

  Widget _step(int i, int current) {
    final done = i < current;
    final isCurrent = i == current;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 26,
            child: Column(
              children: [
                CircleAvatar(
                  radius: 11,
                  backgroundColor: done
                      ? AppColors.ube
                      : isCurrent
                      ? AppColors.calamansi
                      : AppColors.grayChip,
                  child: done
                      ? const Icon(Icons.check, size: 14, color: Colors.white)
                      : null,
                ),
                if (i < _steps.length - 1)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: done ? AppColors.ube : AppColors.grayChip,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _steps[i].$1,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: (done || isCurrent)
                        ? AppColors.ink
                        : AppColors.muted,
                  ),
                ),
                Text(
                  _steps[i].$2,
                  style: const TextStyle(color: AppColors.muted, fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<OrdersViewModel>();
    final order = vm.byId(orderId);
    if (order == null) {
      return const Scaffold(body: Center(child: Text('Order not found')));
    }
    final stopped =
        order.status == OrderStatus.cancelled ||
        order.status == OrderStatus.declined;
    final current = order.status.index.clamp(0, 4);
    final canCancel =
        order.status == OrderStatus.pending ||
        order.status == OrderStatus.confirmed;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: CircleBack(fallback: '/orders'),
                  ),
                  const SizedBox(height: 14),
                  ScreenTitle('Order #${order.orderNumber}'),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      StatusPill(order.status),
                      const SizedBox(width: 8),
                      Text(
                        'Pickup ${order.pickupTime}',
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  AppCard(
                    padding: const EdgeInsets.all(18),
                    child: stopped
                        ? Row(
                            children: [
                              const Icon(
                                Icons.cancel_outlined,
                                color: AppColors.red,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'This order was ${order.status.label.toLowerCase()}. Portions were returned to stock.',
                                  style: const TextStyle(
                                    color: AppColors.red,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
                          )
                        : Column(
                            children: [
                              for (var i = 0; i < _steps.length; i++)
                                _step(i, current),
                            ],
                          ),
                  ),
                  const SizedBox(height: 14),
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Order details',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 10),
                        for (final l in order.lines)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  '${l.qty}× ${l.item.name}',
                                  style: const TextStyle(fontSize: 13),
                                ),
                                Text(
                                  peso(l.total),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        const Divider(height: 20),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Total · ${order.paid
                                  ? 'Paid with ${order.paymentMethod.shortLabel}'
                                  : order.paymentMethod.isOnline
                                  ? 'Awaiting payment'
                                  : 'Pay at pickup'}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                            Text(
                              peso(order.total),
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 18,
                                color: AppColors.ube,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (canCancel)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                child: Column(
                  children: [
                    const Text(
                      'Cancelling returns the portions to stock.',
                      style: TextStyle(fontSize: 11, color: AppColors.muted),
                    ),
                    const SizedBox(height: 8),
                    AppButton(
                      'Cancel order (before cutoff)',
                      style: BtnStyle.dangerOutlined,
                      onPressed: () async {
                        final ok = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            backgroundColor: Colors.white,
                            title: const Text('Cancel this order?'),
                            content: const Text(
                              'The reserved portions will go back to stock.',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(ctx, false),
                                child: const Text('Keep order'),
                              ),
                              FilledButton(
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.red,
                                ),
                                onPressed: () => Navigator.pop(ctx, true),
                                child: const Text('Cancel order'),
                              ),
                            ],
                          ),
                        );
                        if (ok == true) vm.cancel(order);
                      },
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// -------------------------------------------------- 16 Notifications
class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<OrdersViewModel>();
    final list = vm.notifications;

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 16, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const CircleBack(),
                  TextButton(
                    onPressed: vm.markAllRead,
                    child: const Text('Mark all read'),
                  ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(24, 8, 24, 12),
              child: ScreenTitle('Notifications'),
            ),
            Expanded(
              child: list.isEmpty
                  ? const Center(
                      child: Text(
                        'You are all caught up.',
                        style: TextStyle(color: AppColors.muted),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                      itemCount: list.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 10),
                      itemBuilder: (_, i) {
                        final n = list[i];
                        return Dismissible(
                          key: ValueKey(n.id),
                          onDismissed: (_) => vm.dismiss(n),
                          background: Container(
                            decoration: BoxDecoration(
                              color: AppColors.redSoft,
                              borderRadius: BorderRadius.circular(18),
                            ),
                          ),
                          child: AppCard(
                            color: n.read
                                ? Colors.white
                                : const Color(0xFFFBF8FF),
                            border: n.read
                                ? null
                                : Border.all(color: AppColors.ubeLight),
                            onTap: () {
                              vm.markRead(n);
                              if (n.orderId != null) {
                                context.push('/track/${n.orderId}');
                              }
                            },
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    color: AppColors.ubeLight,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(
                                    n.icon,
                                    size: 20,
                                    color: AppColors.ube,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        n.title,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 13,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        n.body,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.muted,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        n.ago,
                                        style: const TextStyle(
                                          fontSize: 10,
                                          color: AppColors.muted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (!n.read)
                                  Container(
                                    width: 8,
                                    height: 8,
                                    margin: const EdgeInsets.only(top: 4),
                                    decoration: const BoxDecoration(
                                      color: AppColors.red,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

// ------------------------------------------------------- 17 Profile
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _editProfile(BuildContext context) async {
    final auth = context.read<AuthViewModel>();
    final name = TextEditingController(text: auth.user?.name);
    final phone = TextEditingController(text: auth.user?.phone);
    final save = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text('Edit profile'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: name,
              decoration: const InputDecoration(hintText: 'Full name'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(hintText: 'Mobile number'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (save == true && name.text.trim().isNotEmpty) {
      auth.updateProfile(name.text, phone.text);
    }
    name.dispose();
    phone.dispose();
  }

  Future<void> _deleteAccount(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text('Delete your account?'),
        content: const Text('This removes your profile and cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      context.read<AuthViewModel>().logout();
      context.go('/welcome');
    }
  }

  Widget _row(
    IconData icon,
    String label,
    VoidCallback onTap, {
    bool divider = true,
  }) {
    return Column(
      children: [
        ListTile(
          leading: Icon(icon, color: AppColors.ube, size: 22),
          title: Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
          ),
          trailing: const Icon(Icons.chevron_right, color: AppColors.muted),
          onTap: onTap,
        ),
        if (divider) const Divider(height: 1, indent: 16, endIndent: 16),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthViewModel>();
    final user = auth.user;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const ScreenTitle('Profile'),
            const SizedBox(height: 16),
            AppCard(
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: AppColors.calamansi,
                    child: Text(
                      auth.initials,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.name ?? '',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          user?.phone ?? '',
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            AppCard(
              color: AppColors.ubeLight,
              child: Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Seller mode',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                        Text(
                          'Switch to manage your store',
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: auth.mode == AppMode.seller,
                    activeTrackColor: AppColors.ube,
                    onChanged: (v) => switchMode(
                      context,
                      v ? AppMode.seller : AppMode.customer,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _row(
                    Icons.person_outline,
                    'Edit profile',
                    () => _editProfile(context),
                  ),
                  _row(
                    Icons.receipt_long_outlined,
                    'My orders',
                    () => context.go('/orders'),
                  ),
                  _row(
                    Icons.notifications_none,
                    'Notifications',
                    () => context.push('/notifications'),
                  ),
                  _row(
                    Icons.storefront_outlined,
                    auth.hasStore ? 'My store' : 'Open my store',
                    () => auth.hasStore
                        ? switchMode(context, AppMode.seller)
                        : context.push('/open-store'),
                    divider: false,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            AppButton(
              'Log out',
              style: BtnStyle.dangerOutlined,
              onPressed: () {
                auth.logout();
                context.go('/login');
              },
            ),
            const SizedBox(height: 6),
            Center(
              child: TextButton(
                onPressed: () => _deleteAccount(context),
                child: const Text(
                  'Delete my account',
                  style: TextStyle(color: AppColors.red),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
