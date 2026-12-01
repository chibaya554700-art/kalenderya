import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';
import '../../providers/auth_viewmodel.dart';
import '../../providers/seller_viewmodel.dart';

Widget _noStore(BuildContext context) => Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('You do not have a store yet.',
                    style: TextStyle(color: AppColors.muted)),
                const SizedBox(height: 14),
                AppButton('Open my store',
                    onPressed: () => context.push('/open-store')),
                TextButton(
                  onPressed: () => switchMode(context, AppMode.customer),
                  child: const Text('Back to Customer mode'),
                ),
              ],
            ),
          ),
        ),
      ),
    );

Widget _label(String t) => Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 6),
      child: Text(t,
          style: const TextStyle(
              fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.muted)),
    );

Future<bool> _confirm(BuildContext context, String title, String body,
    String action) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: Colors.white,
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel')),
        FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(action)),
      ],
    ),
  );
  return ok == true;
}

// -------------------------------------------------------- 18 Open my store
class OpenStoreScreen extends StatefulWidget {
  const OpenStoreScreen({super.key});

  @override
  State<OpenStoreScreen> createState() => _OpenStoreScreenState();
}

class _OpenStoreScreenState extends State<OpenStoreScreen> {
  final _name = TextEditingController();
  final _location = TextEditingController();
  final _desc = TextEditingController();
  String _category = 'Ulam';
  bool _cash = true;
  bool _online = true;

  @override
  void dispose() {
    _name.dispose();
    _location.dispose();
    _desc.dispose();
    super.dispose();
  }

  bool get _valid =>
      _name.text.trim().isNotEmpty &&
      _location.text.trim().isNotEmpty &&
      (_cash || _online);

  void _create() {
    context.read<AuthViewModel>().openStore(
          name: _name.text,
          category: _category,
          location: _location.text,
          description: _desc.text,
          cash: _cash,
          online: _online,
        );
    context.go('/seller');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  const Align(
                      alignment: Alignment.centerLeft, child: CircleBack()),
                  const SizedBox(height: 16),
                  const ScreenTitle('Open my store'),
                  const SizedBox(height: 4),
                  const Text('Tell customers about your karenderya.',
                      style: TextStyle(color: AppColors.muted, fontSize: 13)),
                  _label('Store name'),
                  TextField(
                    controller: _name,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                        hintText: "e.g., Aling Nena's Karenderya"),
                  ),
                  _label('Category'),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final c in const ['Ulam', 'Silog', 'Merienda', 'Drinks'])
                        ChoiceChip(
                          label: Text(c),
                          selected: _category == c,
                          showCheckmark: false,
                          selectedColor: AppColors.ube,
                          backgroundColor: Colors.white,
                          side: BorderSide(
                              color: _category == c
                                  ? AppColors.ube
                                  : AppColors.line),
                          labelStyle: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                              color: _category == c
                                  ? Colors.white
                                  : AppColors.ink),
                          onSelected: (_) => setState(() => _category = c),
                        ),
                    ],
                  ),
                  _label('Pickup location'),
                  TextField(
                    controller: _location,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      hintText: 'Street or landmark',
                      suffixIcon: Icon(Icons.location_on_outlined),
                    ),
                  ),
                  _label('Short description'),
                  TextField(
                    controller: _desc,
                    maxLines: 3,
                    decoration:
                        const InputDecoration(hintText: 'What do you cook?'),
                  ),
                  _label('Accepted payments'),
                  _PayCheck(
                      label: 'Cash on pickup',
                      value: _cash,
                      onChanged: (v) => setState(() => _cash = v)),
                  const SizedBox(height: 8),
                  _PayCheck(
                      label: 'Online (GCash, Maya)',
                      value: _online,
                      onChanged: (v) => setState(() => _online = v)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
              child: AppButton('Create my store',
                  onPressed: _valid ? _create : null),
            ),
          ],
        ),
      ),
    );
  }
}

class _PayCheck extends StatelessWidget {
  const _PayCheck(
      {required this.label, required this.value, required this.onChanged});
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      onTap: () => onChanged(!value),
      child: Row(
        children: [
          Checkbox(
            value: value,
            activeColor: AppColors.ube,
            onChanged: (v) => onChanged(v ?? false),
          ),
          Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

// ----------------------------------------------------- 19 Seller dashboard
class SellerHomeScreen extends StatelessWidget {
  const SellerHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthViewModel>();
    final vm = context.watch<SellerViewModel>();
    final store = vm.store;
    if (store == null) return _noStore(context);
    final pending = vm.pending;

    Widget stat(String value, String label) => Expanded(
          child: AppCard(
            onTap: () => context.go('/seller/orders'),
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
            child: Column(
              children: [
                Text(value,
                    style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ube)),
                const SizedBox(height: 2),
                Text(label,
                    textAlign: TextAlign.center,
                    style:
                        const TextStyle(fontSize: 10, color: AppColors.muted)),
              ],
            ),
          ),
        );

    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          PurpleHeader(
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(store.name,
                              maxLines: 2,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800)),
                          const SizedBox(height: 2),
                          const Text('SELLER MODE',
                              style: TextStyle(
                                  color: AppColors.calamansi,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.6)),
                        ],
                      ),
                    ),
                    const HeaderActions(),
                  ],
                ),
                const SizedBox(height: 16),
                ModeToggle(
                  mode: auth.mode,
                  onChanged: (m) => switchMode(context, m),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
            child: AppCard(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                            store.isOpen
                                ? 'Store is open for orders'
                                : 'Store is closed',
                            style: const TextStyle(
                                fontWeight: FontWeight.w800, fontSize: 14)),
                        Text(
                            store.isOpen
                                ? 'Customers can reserve today'
                                : 'Customers cannot reserve right now',
                            style: const TextStyle(
                                color: AppColors.muted, fontSize: 11)),
                      ],
                    ),
                  ),
                  Switch(
                    value: store.isOpen,
                    activeTrackColor: AppColors.ube,
                    onChanged: vm.toggleOpen,
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
            child: Row(
              children: [
                stat('${vm.newCount}', 'New orders'),
                const SizedBox(width: 10),
                stat('${vm.reservedPortions}/${vm.totalPortions}',
                    'Portions\nreserved'),
                const SizedBox(width: 10),
                stat('${vm.paidOnline}', 'Paid online'),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
            child: AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("Today's menu · ${dateLabel(DateTime.now())}",
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800, fontSize: 13)),
                            Text(
                                '${vm.items.length} items · Cutoff ${store.cutoffLabel}',
                                style: const TextStyle(
                                    color: AppColors.muted, fontSize: 11)),
                          ],
                        ),
                      ),
                      OutlinedButton(
                        onPressed: () => context.go('/seller/menu'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.ube,
                          side: const BorderSide(color: AppColors.ube),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20)),
                        ),
                        child: const Text('Edit menu'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: vm.reservedPct,
                      minHeight: 8,
                      color: AppColors.ube,
                      backgroundColor: AppColors.ubeLight,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text('${(vm.reservedPct * 100).round()}% reserved',
                      style: const TextStyle(
                          fontSize: 11, color: AppColors.muted)),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 18, 24, 8),
            child: SectionHeader('Incoming orders',
                action: 'See all',
                onAction: () => context.go('/seller/orders')),
          ),
          if (pending.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(
                  child: Text('No new orders yet.',
                      style: TextStyle(color: AppColors.muted))),
            )
          else
            for (final o in pending.take(3))
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 10),
                child: SellerOrderCard(order: o, showActions: true),
              ),
        ],
      ),
    );
  }
}

class SellerOrderCard extends StatelessWidget {
  const SellerOrderCard(
      {super.key, required this.order, this.showActions = false});
  final Order order;
  final bool showActions;

  @override
  Widget build(BuildContext context) {
    final vm = context.read<SellerViewModel>();
    return AppCard(
      onTap: () => context.push('/seller/order/${order.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('#${order.orderNumber} · ${order.customerName}',
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, fontSize: 14)),
              PayTag(order),
            ],
          ),
          const SizedBox(height: 4),
          Text(order.itemsSummary,
              style: const TextStyle(color: AppColors.muted, fontSize: 12)),
          const SizedBox(height: 2),
          Text('Pickup ${order.pickupTime}',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
          if (showActions) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 42,
                    child: OutlinedButton(
                      onPressed: () => vm.decline(order),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.ube,
                        side: const BorderSide(color: AppColors.ube),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(22)),
                      ),
                      child: const Text('Decline'),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SizedBox(
                    height: 42,
                    child: FilledButton(
                      onPressed: () => vm.accept(order),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.ube,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(22)),
                      ),
                      child: const Text('Accept'),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

// ----------------------------------------------- 20 Daily menu management
class SellerMenuScreen extends StatefulWidget {
  const SellerMenuScreen({super.key});

  @override
  State<SellerMenuScreen> createState() => _SellerMenuScreenState();
}

class _SellerMenuScreenState extends State<SellerMenuScreen> {
  int _day = 0;

  List<DateTime> get _days {
    final n = DateTime.now();
    return List.generate(3, (i) => DateTime(n.year, n.month, n.day + i));
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SellerViewModel>();
    final store = vm.store;
    if (store == null) return _noStore(context);

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(24, 16, 24, 8),
              child: ScreenTitle('Menu'),
            ),
            DayChips(
                days: _days,
                selected: _day,
                onSelect: (i) => setState(() => _day = i)),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 10, 24, 0),
              child: AppCard(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: Row(
                  children: [
                    const Icon(Icons.access_time,
                        size: 18, color: AppColors.ube),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text('Order cutoff time',
                          style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                    InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () async {
                        final t = await showTimePicker(
                            context: context, initialTime: store.cutoff);
                        if (t != null) vm.setCutoff(t);
                      },
                      child: Pill(store.cutoffLabel,
                          bg: AppColors.ubeLight, fg: AppColors.ube),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 10, 24, 6),
              child: AppButton("Copy yesterday's menu",
                  style: BtnStyle.outlined, onPressed: () {
                vm.copyYesterday();
                snack(context, "Yesterday's menu copied.");
              }),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 4),
              child: Row(
                children: const [
                  Expanded(
                      child: Text('ITEM',
                          style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: AppColors.muted))),
                  Text('PORTIONS',
                      style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: AppColors.muted)),
                  SizedBox(width: 70),
                  Text('ON',
                      style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: AppColors.muted)),
                  SizedBox(width: 14),
                ],
              ),
            ),
            Expanded(
              child: vm.items.isEmpty
                  ? const Center(
                      child: Text('No items yet. Tap Add item.',
                          style: TextStyle(color: AppColors.muted)))
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
                      itemCount: vm.items.length,
                      separatorBuilder: (context, index) => const SizedBox(height: 8),
                      itemBuilder: (_, i) {
                        final item = vm.items[i];
                        return AppCard(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                          onTap: () =>
                              context.push('/seller/item?id=${item.id}'),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(item.name,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 13)),
                                    Text(peso(item.price),
                                        style: const TextStyle(
                                            color: AppColors.muted,
                                            fontSize: 11)),
                                  ],
                                ),
                              ),
                              QtyStepper(
                                qty: item.stockLimit,
                                onChanged: (v) => vm.setPortions(item, v),
                              ),
                              Switch(
                                value: item.isAvailable,
                                activeTrackColor: AppColors.ube,
                                onChanged: (v) => vm.setAvailable(item, v),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 6, 24, 12),
              child: Row(
                children: [
                  Expanded(
                    child: AppButton('Add item',
                        icon: Icons.add,
                        style: BtnStyle.outlined,
                        onPressed: () => context.push('/seller/item')),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: AppButton('Save menu',
                        onPressed: () => snack(context, 'Menu saved.')),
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

// ------------------------------------------------------ 21 Add / edit item
class AddEditItemScreen extends StatefulWidget {
  const AddEditItemScreen({super.key, this.itemId});
  final String? itemId;

  @override
  State<AddEditItemScreen> createState() => _AddEditItemScreenState();
}

class _AddEditItemScreenState extends State<AddEditItemScreen> {
  final _name = TextEditingController();
  final _price = TextEditingController();
  final _desc = TextEditingController();
  int _portions = 20;
  bool _available = true;
  MenuItem? _existing;
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    if (widget.itemId != null) {
      _existing = context.read<SellerViewModel>().itemById(widget.itemId!);
      final e = _existing;
      if (e != null) {
        _name.text = e.name;
        _price.text = e.price.toString();
        _desc.text = e.description;
        _portions = e.stockLimit;
        _available = e.isAvailable;
      }
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _desc.dispose();
    super.dispose();
  }

  void _save() {
    final price = int.tryParse(_price.text.trim());
    if (_name.text.trim().isEmpty || price == null || price <= 0) {
      snack(context, 'Enter an item name and a valid price.');
      return;
    }
    context.read<SellerViewModel>().saveItem(
          existing: _existing,
          name: _name.text.trim(),
          price: price,
          description: _desc.text.trim(),
          portions: _portions,
          available: _available,
        );
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final editing = _existing != null;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  const Align(
                      alignment: Alignment.centerLeft, child: CircleBack()),
                  const SizedBox(height: 16),
                  ScreenTitle(editing ? 'Edit item' : 'Add item'),
                  const SizedBox(height: 16),
                  InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => snack(context,
                        'Photo is optional. Add image_picker to enable uploads.'),
                    child: Container(
                      height: 120,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.line, width: 1.5),
                      ),
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.photo_camera_outlined,
                              color: AppColors.ube),
                          SizedBox(height: 6),
                          Text('Add photo (optional)',
                              style: TextStyle(
                                  color: AppColors.ube,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12)),
                        ],
                      ),
                    ),
                  ),
                  _label('Item name'),
                  TextField(
                    controller: _name,
                    textCapitalization: TextCapitalization.words,
                    decoration:
                        const InputDecoration(hintText: 'e.g., Chicken Adobo'),
                  ),
                  _label('Price (₱)'),
                  TextField(
                    controller: _price,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(hintText: '0'),
                  ),
                  _label('Description (optional)'),
                  TextField(
                    controller: _desc,
                    decoration:
                        const InputDecoration(hintText: 'Short description'),
                  ),
                  const SizedBox(height: 14),
                  AppCard(
                    child: Row(
                      children: [
                        const Text('Daily portions',
                            style: TextStyle(fontWeight: FontWeight.w700)),
                        const Spacer(),
                        QtyStepper(
                          qty: _portions,
                          onChanged: (v) => setState(() => _portions = v),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  AppCard(
                    child: Row(
                      children: [
                        const Text('Available today',
                            style: TextStyle(fontWeight: FontWeight.w700)),
                        const Spacer(),
                        Switch(
                          value: _available,
                          activeTrackColor: AppColors.ube,
                          onChanged: (v) => setState(() => _available = v),
                        ),
                      ],
                    ),
                  ),
                  if (editing)
                    Center(
                      child: TextButton(
                        onPressed: () async {
                          final vm = context.read<SellerViewModel>();
                          final ok = await _confirm(context, 'Delete this item?',
                              '${_existing!.name} will be removed from your menu.',
                              'Delete');
                          if (ok) {
                            vm.deleteItem(_existing!);
                            if (context.mounted) context.pop();
                          }
                        },
                        child: const Text('Delete this item',
                            style: TextStyle(color: AppColors.red)),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
              child: AppButton('Save item', onPressed: _save),
            ),
          ],
        ),
      ),
    );
  }
}

// ------------------------------------------------------ 22 Incoming orders
class SellerOrdersScreen extends StatefulWidget {
  const SellerOrdersScreen({super.key});

  @override
  State<SellerOrdersScreen> createState() => _SellerOrdersScreenState();
}

class _SellerOrdersScreenState extends State<SellerOrdersScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SellerViewModel>();
    if (vm.store == null) return _noStore(context);
    final list = vm.ordersForTab(_tab);
    final labels = [
      'New (${vm.ordersForTab(0).length})',
      'Preparing',
      'Ready',
      'Done',
    ];

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(24, 16, 24, 12),
              child: ScreenTitle('Orders'),
            ),
            SizedBox(
              height: 36,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 24),
                itemCount: labels.length,
                separatorBuilder: (context, index) => const SizedBox(width: 8),
                itemBuilder: (_, i) => ChoiceChip(
                  label: Text(labels[i]),
                  selected: _tab == i,
                  showCheckmark: false,
                  selectedColor: AppColors.ube,
                  backgroundColor: Colors.white,
                  side: BorderSide(
                      color: _tab == i ? AppColors.ube : AppColors.line),
                  labelStyle: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                      color: _tab == i ? Colors.white : AppColors.ink),
                  onSelected: (_) => setState(() => _tab = i),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: list.isEmpty
                  ? const Center(
                      child: Text('Nothing here yet.',
                          style: TextStyle(color: AppColors.muted)))
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                      itemCount: list.length,
                      separatorBuilder: (context, index) => const SizedBox(height: 10),
                      itemBuilder: (_, i) => SellerOrderCard(order: list[i]),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

// ----------------------------------------------- 23 Seller order details
class SellerOrderDetailScreen extends StatelessWidget {
  const SellerOrderDetailScreen({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SellerViewModel>();
    final order = vm.orderById(orderId);
    if (order == null) {
      return const Scaffold(body: Center(child: Text('Order not found')));
    }

    final nextLabel = switch (order.status) {
      OrderStatus.confirmed => 'Start preparing',
      OrderStatus.preparing => 'Ready for pickup',
      OrderStatus.ready => 'Mark as completed',
      _ => null,
    };
    final closed = !order.status.isActive;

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
                      child: CircleBack(fallback: '/seller/orders')),
                  const SizedBox(height: 14),
                  ScreenTitle('Order #${order.orderNumber}'),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      StatusPill(order.status),
                      const SizedBox(width: 8),
                      Text('Pickup ${order.pickupTime}',
                          style: const TextStyle(
                              color: AppColors.muted, fontSize: 12)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  AppCard(
                    child: Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: AppColors.ubeLight,
                          child: Text(
                            order.customerName
                                .split(' ')
                                .where((p) => p.isNotEmpty)
                                .map((p) => p[0])
                                .take(2)
                                .join()
                                .toUpperCase(),
                            style: const TextStyle(
                                color: AppColors.ube,
                                fontWeight: FontWeight.w800),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(order.customerName,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800)),
                            Text(order.customerPhone,
                                style: const TextStyle(
                                    color: AppColors.muted, fontSize: 12)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('ITEMS',
                            style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: AppColors.muted)),
                        const SizedBox(height: 8),
                        for (final l in order.lines)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('${l.qty}× ${l.item.name}'),
                                Text(peso(l.total),
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700)),
                              ],
                            ),
                          ),
                        if (order.note.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text('Note: ${order.note}',
                              style: const TextStyle(
                                  color: AppColors.muted, fontSize: 12)),
                        ],
                        const Divider(height: 20),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Total',
                                style: TextStyle(fontWeight: FontWeight.w800)),
                            Text(peso(order.total),
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 20,
                                    color: AppColors.ube)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('PAYMENT',
                                style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.muted)),
                            order.paid
                                ? PayTag(order)
                                : Pill(
                                    '${order.paymentMethod.shortLabel} · Unpaid',
                                    bg: AppColors.calamansiSoft,
                                    fg: AppColors.calamansiText),
                          ],
                        ),
                        if (!order.paid && !closed) ...[
                          const SizedBox(height: 12),
                          AppButton('Mark as paid',
                              style: BtnStyle.outlined,
                              onPressed: () => vm.markPaid(order)),
                        ],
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
                  if (order.status == OrderStatus.pending) ...[
                    AppButton('Accept order',
                        onPressed: () => vm.accept(order)),
                    const SizedBox(height: 10),
                    AppButton('Decline order',
                        style: BtnStyle.dangerOutlined,
                        onPressed: () async {
                      final ok = await _confirm(
                          context,
                          'Decline this order?',
                          'The portions return to stock and the customer is notified.',
                          'Decline');
                      if (ok) vm.decline(order);
                    }),
                  ] else if (nextLabel != null)
                    AppButton(nextLabel, onPressed: () => vm.advance(order)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ------------------------------------------------------ 24 Store settings
class StoreSettingsScreen extends StatefulWidget {
  const StoreSettingsScreen({super.key});

  @override
  State<StoreSettingsScreen> createState() => _StoreSettingsScreenState();
}

class _StoreSettingsScreenState extends State<StoreSettingsScreen> {
  final _name = TextEditingController();
  final _location = TextEditingController();
  bool _cash = true;
  bool _online = true;
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    final s = context.read<SellerViewModel>().store;
    if (s != null) {
      _loaded = true;
      _name.text = s.name;
      _location.text = s.pickupLocation;
      _cash = s.acceptsCash;
      _online = s.acceptsOnline;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _location.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SellerViewModel>();
    final store = vm.store;
    if (store == null) return _noStore(context);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  const ScreenTitle('Store settings'),
                  _label('Store name'),
                  TextField(controller: _name),
                  _label('Pickup location'),
                  TextField(
                    controller: _location,
                    decoration: const InputDecoration(
                        suffixIcon: Icon(Icons.location_on_outlined)),
                  ),
                  _label('Accepted payments'),
                  _PayCheck(
                      label: 'Cash on pickup',
                      value: _cash,
                      onChanged: (v) => setState(() => _cash = v)),
                  const SizedBox(height: 8),
                  _PayCheck(
                      label: 'Online (GCash, Maya)',
                      value: _online,
                      onChanged: (v) => setState(() => _online = v)),
                  const SizedBox(height: 14),
                  AppCard(
                    color: AppColors.ubeLight,
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text('Store open for orders',
                              style: TextStyle(fontWeight: FontWeight.w800)),
                        ),
                        Switch(
                          value: store.isOpen,
                          activeTrackColor: AppColors.ube,
                          onChanged: vm.toggleOpen,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
              child: Column(
                children: [
                  AppButton('Save changes', onPressed: () {
                    if (_name.text.trim().isEmpty || !(_cash || _online)) {
                      snack(context,
                          'Enter a store name and accept at least one payment.');
                      return;
                    }
                    vm.saveStore(
                      name: _name.text,
                      location: _location.text,
                      cash: _cash,
                      online: _online,
                    );
                    snack(context, 'Store updated.');
                  }),
                  const SizedBox(height: 10),
                  AppButton('Deactivate my store',
                      style: BtnStyle.dangerOutlined, onPressed: () async {
                    final auth = context.read<AuthViewModel>();
                    final ok = await _confirm(
                        context,
                        'Deactivate your store?',
                        'Customers will no longer see it. You can open a new store later.',
                        'Deactivate');
                    if (ok) {
                      vm.deactivate();
                      auth.setMode(AppMode.customer);
                      if (context.mounted) context.go('/home');
                    }
                  }),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}