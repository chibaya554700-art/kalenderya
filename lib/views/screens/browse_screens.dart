import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';
import '../../providers/auth_viewmodel.dart';
import '../../providers/cart_viewmodel.dart';
import '../../providers/customer_viewmodel.dart';
import '../../providers/orders_viewmodel.dart';

/// Adds to the cart. If the cart holds another store's items, asks first
/// (one cart = one store). Returns true when the item ended up in the cart.
Future<bool> addToCart(
  BuildContext context,
  Store s,
  MenuItem item, {
  int qty = 1,
}) async {
  if (context.read<AuthViewModel>().role != AccountRole.customer) return false;
  final cart = context.read<CartViewModel>();
  final customer = context.read<CustomerViewModel>();
  final pickupDate = customer.days[customer.dayIndex];
  if (cart.add(s, item, qty: qty, date: pickupDate)) return true;
  final switchingDate = cart.store?.id == s.id;
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: Colors.white,
      title: const Text('Start a new cart?'),
      content: Text(
        switchingDate
            ? 'Your cart is for ${formatPickupDate(cart.pickupDate!)}. Adding ${item.name} for ${formatPickupDate(pickupDate)} will clear it.'
            : 'Your cart has items from ${cart.store?.name}. Adding ${item.name} from ${s.name} will clear it.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Keep my cart'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Start new cart'),
        ),
      ],
    ),
  );
  if (ok == true) {
    cart.startNew(s, item, qty: qty, date: pickupDate);
    return true;
  }
  return false;
}

// ------------------------------------------------------ Store card (06/07)
class StoreCard extends StatelessWidget {
  const StoreCard({
    super.key,
    required this.store,
    required this.left,
    required this.onTap,
  });

  final Store store;
  final int left;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final closed = !store.isOpen;
    final rating = context.watch<CustomerViewModel>().storeRating(store.id);
    return AppCard(
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 84,
            clipBehavior: Clip.antiAlias,
            decoration: const BoxDecoration(
              color: AppColors.ubeLight,
              borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
            ),
            child: Stack(
              children: [
                Positioned.fill(
                  child: StorePhoto(
                    data: store.photoBase64,
                    url: store.photoUrl,
                    width: double.infinity,
                    height: 84,
                  ),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: PortionBadge(left: left, closed: closed),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        store.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    RatingLabel(summary: rating),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${store.description} · Pickup only',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.muted, fontSize: 10),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      Icons.access_time,
                      size: 13,
                      color: closed ? AppColors.muted : AppColors.ube,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        closed
                            ? 'Cutoff passed'
                            : 'Order until ${store.cutoffLabel}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: closed ? AppColors.muted : AppColors.ube,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------- 06 Home (dashboard)
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthViewModel>();
    final vm = context.watch<CustomerViewModel>();
    final active = context.watch<OrdersViewModel>().activeOrder;
    final open = vm.openStores;

    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          PurpleHeader(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Magandang araw, ${auth.firstName}',
                            style: const TextStyle(
                              color: Color(0xCCFFFFFF),
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            "What's for lunch today?",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              height: 1.15,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const HeaderActions(),
                  ],
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: GestureDetector(
              onTap: () => context.go('/browse'),
              child: const AbsorbPointer(
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'Search karenderya or dish',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          DayChips(days: vm.days, selected: vm.dayIndex, onSelect: vm.setDay),
          if (active != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 14, 24, 0),
              child: GestureDetector(
                onTap: () => context.push('/track/${active.id}'),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(width: 5, color: AppColors.calamansi),
                        Expanded(
                          child: Container(
                            color: AppColors.calamansiSoft,
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text(
                                      'YOUR ACTIVE ORDER',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.calamansiText,
                                      ),
                                    ),
                                    Pill(
                                      active.status.label,
                                      bg: const Color(0xFFFFE08A),
                                      fg: AppColors.calamansiText,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  '#${active.orderNumber} · ${active.storeName}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text(
                                      'Pickup time',
                                      style: TextStyle(
                                        color: AppColors.muted,
                                        fontSize: 12,
                                      ),
                                    ),
                                    Text(
                                      active.pickupTime,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 18, 24, 10),
            child: SectionHeader(
              'Open for orders today',
              action: 'See all',
              onAction: () => context.go('/browse'),
            ),
          ),
          SizedBox(
            height: 196,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 24),
              itemCount: open.length,
              separatorBuilder: (context, index) => const SizedBox(width: 12),
              itemBuilder: (_, i) => SizedBox(
                width: 220,
                child: StoreCard(
                  store: open[i],
                  left: vm.portionsLeft(open[i]),
                  onTap: () => context.push('/store/${open[i].id}'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------- 07 Browse karenderyas
class BrowseScreen extends StatelessWidget {
  const BrowseScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CustomerViewModel>();
    final stores = vm.stores;

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(24, 16, 24, 12),
              child: ScreenTitle('Karenderyas'),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: TextField(
                onChanged: vm.setQuery,
                decoration: const InputDecoration(
                  hintText: 'Search by name or dish',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 36,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 24),
                itemCount: CustomerViewModel.categories.length,
                separatorBuilder: (context, index) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final c = CustomerViewModel.categories[i];
                  final sel = vm.category == c;
                  return ChoiceChip(
                    label: Text(c),
                    selected: sel,
                    showCheckmark: false,
                    selectedColor: AppColors.ube,
                    backgroundColor: Colors.white,
                    side: BorderSide(
                      color: sel ? AppColors.ube : AppColors.line,
                    ),
                    labelStyle: TextStyle(
                      color: sel ? Colors.white : AppColors.ink,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                    onSelected: (_) => vm.setCategory(c),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 14, 24, 8),
              child: Text(
                '${vm.openCount} open today',
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Expanded(
              child: vm.loading
                  ? const SkeletonView() // Screen 28
                  : stores.isEmpty
                  ? const Center(
                      child: Text(
                        'No karenderyas found.',
                        style: TextStyle(color: AppColors.muted),
                      ),
                    )
                  : GridView.builder(
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
                            childAspectRatio: 0.78,
                          ),
                      itemCount: stores.length,
                      itemBuilder: (_, i) => StoreCard(
                        store: stores[i],
                        left: vm.portionsLeft(stores[i]),
                        onTap: () => context.push('/store/${stores[i].id}'),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

// ------------------------------------------------------- 08 Store menu
class StoreMenuScreen extends StatelessWidget {
  const StoreMenuScreen({super.key, required this.storeId});
  final String storeId;

  String _timeLeft(TimeOfDay c) {
    final now = TimeOfDay.now();
    final m = (c.hour * 60 + c.minute) - (now.hour * 60 + now.minute);
    if (m <= 0) return 'Cutoff passed';
    final h = m ~/ 60;
    return h > 0 ? '${h}h ${m % 60}m left' : '${m}m left';
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CustomerViewModel>();
    final cart = context.watch<CartViewModel>();
    final store = vm.store(storeId);
    if (store == null) {
      return const Scaffold(body: Center(child: Text('Store not found')));
    }
    final items = vm.menuOf(store);
    final showCartBar = cart.count > 0 && cart.store?.id == store.id;

    return Scaffold(
      backgroundColor: AppColors.ubeLight,
      body: Stack(
        children: [
          Column(
            children: [
              SizedBox(
                height: MediaQuery.of(context).padding.top + 130,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: StorePhoto(
                        data: store.photoBase64,
                        url: store.photoUrl,
                        width: double.infinity,
                        height: double.infinity,
                        iconSize: 44,
                        placeholderIcon: Icons.storefront_outlined,
                      ),
                    ),
                    Positioned(left: 16, bottom: 40, child: const CircleBack()),
                    Positioned(
                      right: 16,
                      bottom: 40,
                      child: Material(
                        color: Colors.white,
                        elevation: 1,
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () => context.push('/report/${store.id}'),
                          child: const SizedBox(
                            width: 40,
                            height: 40,
                            child: Icon(
                              Icons.flag_outlined,
                              color: AppColors.ink,
                              size: 20,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Container(
                  decoration: const BoxDecoration(
                    color: AppColors.bg,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(28),
                    ),
                  ),
                  child: ListView(
                    padding: EdgeInsets.only(bottom: showCartBar ? 90 : 24),
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(24, 22, 24, 4),
                        child: Text(
                          store.name,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Row(
                          children: [
                            Text(
                              store.isOpen ? 'Open' : 'Closed',
                              style: TextStyle(
                                color: store.isOpen
                                    ? AppColors.green
                                    : AppColors.muted,
                                fontWeight: FontWeight.w800,
                                fontSize: 12,
                              ),
                            ),
                            Text(
                              ' · Pickup only · ${store.description}',
                              style: const TextStyle(
                                color: AppColors.muted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      DayChips(
                        days: vm.days,
                        selected: vm.dayIndex,
                        onSelect: vm.setDay,
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(24, 12, 24, 4),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.calamansiSoft,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.access_time,
                                size: 16,
                                color: AppColors.calamansiText,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Order until ${store.cutoffLabel}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                    color: AppColors.calamansiText,
                                  ),
                                ),
                              ),
                              if (vm.dayIndex == 0)
                                Text(
                                  _timeLeft(store.cutoff),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12,
                                    color: AppColors.calamansiText,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      if (items.isEmpty)
                        EmptyMenuView(onTryAnotherDay: vm.nextDay)
                      else
                        for (final item in items)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
                            child: _MenuItemTile(store: store, item: item),
                          ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (showCartBar)
            Positioned(
              left: 16,
              right: 16,
              bottom: 16,
              child: SafeArea(
                top: false,
                child: Material(
                  color: AppColors.ube,
                  borderRadius: BorderRadius.circular(28),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(28),
                    onTap: () => context.push('/cart'),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 16,
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.shopping_bag_outlined,
                            color: Colors.white,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          const Text(
                            'View cart',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '${cart.count} items · ${peso(cart.total)}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MenuItemTile extends StatelessWidget {
  const _MenuItemTile({required this.store, required this.item});
  final Store store;
  final MenuItem item;

  @override
  Widget build(BuildContext context) {
    final rating = context.watch<CustomerViewModel>().menuItemRating(item.id);
    return AppCard(
      onTap: () => context.push('/item/${store.id}/${item.id}'),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  peso(item.price),
                  style: const TextStyle(
                    color: AppColors.ube,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (rating != null) ...[
                  const SizedBox(height: 3),
                  RatingLabel(summary: rating),
                ],
                const SizedBox(height: 6),
                PortionBadge(left: item.left),
              ],
            ),
          ),
          Stack(
            clipBehavior: Clip.none,
            children: [
              MenuPhoto(data: item.photoData, width: 60, height: 60),
              Positioned(
                right: -6,
                bottom: -6,
                child: Material(
                  color: item.soldOut || !store.isOpen
                      ? AppColors.grayChip
                      : AppColors.ube,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: item.soldOut || !store.isOpen
                        ? null
                        : () => addToCart(context, store, item),
                    child: const SizedBox(
                      width: 28,
                      height: 28,
                      child: Icon(Icons.add, color: Colors.white, size: 18),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// --------------------------------------------- 26 Empty: no menu yet
class EmptyMenuView extends StatelessWidget {
  const EmptyMenuView({super.key, required this.onTryAnotherDay});
  final VoidCallback onTryAnotherDay;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 36, 24, 0),
      child: Column(
        children: [
          Stack(
            alignment: Alignment.bottomRight,
            children: [
              Container(
                width: 96,
                height: 96,
                decoration: const BoxDecoration(
                  color: AppColors.ubeLight,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.calendar_month_outlined,
                  size: 44,
                  color: AppColors.ube,
                ),
              ),
              const CircleAvatar(
                radius: 13,
                backgroundColor: AppColors.calamansi,
                child: Icon(Icons.close, size: 15, color: AppColors.ink),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const Text(
            'No menu posted yet',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          const Text(
            'This karenderya has no menu for the selected date.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.muted, fontSize: 13),
          ),
          const SizedBox(height: 22),
          AppButton(
            'Try another day',
            style: BtnStyle.outlined,
            onPressed: onTryAnotherDay,
          ),
          const SizedBox(height: 10),
          AppButton(
            'Browse other karenderyas',
            onPressed: () => context.go('/browse'),
          ),
        ],
      ),
    );
  }
}

// ----------------------------------------------------- 09 Item detail
class ItemDetailScreen extends StatefulWidget {
  const ItemDetailScreen({
    super.key,
    required this.storeId,
    required this.itemId,
  });
  final String storeId;
  final String itemId;

  @override
  State<ItemDetailScreen> createState() => _ItemDetailScreenState();
}

class _ItemDetailScreenState extends State<ItemDetailScreen> {
  int _qty = 1;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CustomerViewModel>();
    final store = vm.store(widget.storeId);
    final item = vm.item(widget.storeId, widget.itemId);
    if (store == null || item == null) {
      return const Scaffold(body: Center(child: Text('Item not found')));
    }
    final qty = _qty.clamp(1, item.left < 1 ? 1 : item.left);
    final canAdd = !item.soldOut && store.isOpen;
    final rating = vm.menuItemRating(item.id);

    return Scaffold(
      backgroundColor: AppColors.ubeLight,
      body: Column(
        children: [
          SizedBox(
            height: MediaQuery.of(context).padding.top + 200,
            child: Stack(
              children: [
                Positioned.fill(
                  child: MenuPhoto(
                    data: item.photoData,
                    width: double.infinity,
                    height: MediaQuery.of(context).padding.top + 200,
                    iconSize: 64,
                    borderRadius: 0,
                  ),
                ),
                Positioned(
                  left: 16,
                  top: MediaQuery.of(context).padding.top + 8,
                  child: const CircleBack(),
                ),
              ],
            ),
          ),
          Expanded(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                color: AppColors.bg,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.name,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      PortionBadge(left: item.left),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    peso(item.price),
                    style: const TextStyle(
                      color: AppColors.ube,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (rating != null) ...[
                    const SizedBox(height: 4),
                    RatingLabel(summary: rating),
                  ],
                  const SizedBox(height: 10),
                  Text(
                    item.description,
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 18),
                  AppCard(
                    child: Row(
                      children: [
                        const Text(
                          'Quantity',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const Spacer(),
                        QtyStepper(
                          qty: qty,
                          min: 1,
                          max: item.left,
                          onChanged: (v) => setState(() => _qty = v),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.calamansiSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.info_outline,
                          size: 16,
                          color: AppColors.calamansiText,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Portions are held when you place the reservation.',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.calamansiText,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  SafeArea(
                    top: false,
                    child: AppButton(
                      item.soldOut
                          ? 'Sold out'
                          : 'Add to cart · ${peso(item.price * qty)}',
                      onPressed: canAdd
                          ? () async {
                              final added = await addToCart(
                                context,
                                store,
                                item,
                                qty: qty,
                              );
                              if (added && context.mounted) context.pop();
                            }
                          : null,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
