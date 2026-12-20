import 'dart:io';

import '../../providers/seller_viewmodel.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';
import '../../providers/auth_viewmodel.dart';
import '../../services/cloudinary_service.dart';

Widget _noStore(BuildContext context) => Scaffold(
  body: SafeArea(
    child: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'You do not have a store yet.',
              style: TextStyle(color: AppColors.muted),
            ),
            const SizedBox(height: 14),
            AppButton(
              'Set up your store',
              onPressed: () => context.push('/open-store'),
            ),
          ],
        ),
      ),
    ),
  ),
);

Widget _label(String t) => Padding(
  padding: const EdgeInsets.only(top: 14, bottom: 6),
  child: Text(
    t,
    style: const TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w700,
      color: AppColors.muted,
    ),
  ),
);

Future<bool> _confirm(
  BuildContext context,
  String title,
  String body,
  String action,
) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: Colors.white,
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.red),
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(action),
        ),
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
  bool _saving = false;
  XFile? _storePhoto;
  final _imagePicker = ImagePicker();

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

  Future<void> _pickStorePhoto() async {
    try {
      final photo = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 60,
        maxWidth: 500,
      );
      if (photo != null && mounted) setState(() => _storePhoto = photo);
    } catch (_) {
      if (mounted) snack(context, 'Could not open your photos. Try again.');
    }
  }

  Future<void> _create() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final photoUrl = _storePhoto == null
          ? null
          : await CloudinaryService().uploadImage(_storePhoto!);
      if (!mounted) return;
      await context.read<AuthViewModel>().openStore(
        name: _name.text,
        category: _category,
        location: _location.text,
        description: _desc.text,
        cash: _cash,
        online: _online,
        photoUrl: photoUrl,
      );
      if (mounted) context.go('/seller');
    } catch (error) {
      debugPrint('Could not create store: $error');
      if (mounted) {
        snack(
          context,
          'Could not save your store and menu to Firebase. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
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
                    alignment: Alignment.centerLeft,
                    child: CircleBack(),
                  ),
                  const SizedBox(height: 16),
                  const ScreenTitle('Set up your store'),
                  const SizedBox(height: 4),
                  const Text(
                    'Tell customers about your karenderya.',
                    style: TextStyle(color: AppColors.muted, fontSize: 13),
                  ),
                  _label('Store photo (optional)'),
                  InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: _pickStorePhoto,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: Container(
                        height: 120,
                        width: double.infinity,
                        color: Colors.white,
                        child: _storePhoto == null
                            ? const StorePhoto(
                                data: null,
                                url: null,
                                width: double.infinity,
                                height: 120,
                                iconSize: 36,
                                placeholderIcon: Icons.storefront_outlined,
                              )
                            : Image.file(
                                File(_storePhoto!.path),
                                fit: BoxFit.cover,
                              ),
                      ),
                    ),
                  ),
                  _label('Store name'),
                  TextField(
                    controller: _name,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      hintText: "e.g., Aling Nena's Karenderya",
                    ),
                  ),
                  _label('Category'),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final c in const [
                        'Ulam',
                        'Silog',
                        'Merienda',
                        'Drinks',
                      ])
                        ChoiceChip(
                          label: Text(c),
                          selected: _category == c,
                          showCheckmark: false,
                          selectedColor: AppColors.ube,
                          backgroundColor: Colors.white,
                          side: BorderSide(
                            color: _category == c
                                ? AppColors.ube
                                : AppColors.line,
                          ),
                          labelStyle: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                            color: _category == c
                                ? Colors.white
                                : AppColors.ink,
                          ),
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
                    decoration: const InputDecoration(
                      hintText: 'What do you cook?',
                    ),
                  ),
                  _label('Accepted payments'),
                  _PayCheck(
                    label: 'Cash on pickup',
                    value: _cash,
                    onChanged: (v) => setState(() => _cash = v),
                  ),
                  const SizedBox(height: 8),
                  _PayCheck(
                    label: 'Online (GCash, Maya)',
                    value: _online,
                    onChanged: (v) => setState(() => _online = v),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
              child: AppButton(
                _saving ? 'Saving store...' : 'Create my store',
                onPressed: _valid && !_saving ? _create : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PayCheck extends StatelessWidget {
  const _PayCheck({
    required this.label,
    required this.value,
    required this.onChanged,
  });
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
            Text(
              value,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppColors.ube,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 10, color: AppColors.muted),
            ),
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
                          Text(
                            store.name,
                            maxLines: 2,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'SELLER MODE',
                            style: TextStyle(
                              color: AppColors.calamansi,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.6,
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
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                          ),
                        ),
                        Text(
                          store.isOpen
                              ? 'Customers can reserve today'
                              : 'Customers cannot reserve right now',
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 11,
                          ),
                        ),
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
                stat(
                  '${vm.reservedPortions}/${vm.totalPortions}',
                  'Portions\nreserved',
                ),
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
                            Text(
                              "Today's menu · ${dateLabel(DateTime.now())}",
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                              ),
                            ),
                            Text(
                              '${vm.items.length} items · Cutoff ${store.cutoffLabel}',
                              style: const TextStyle(
                                color: AppColors.muted,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      OutlinedButton(
                        onPressed: () => context.go('/seller/menu'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.ube,
                          side: const BorderSide(color: AppColors.ube),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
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
                  Text(
                    '${(vm.reservedPct * 100).round()}% reserved',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 18, 24, 8),
            child: SectionHeader(
              'Incoming orders',
              action: 'See all',
              onAction: () => context.go('/seller/orders'),
            ),
          ),
          if (pending.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(
                child: Text(
                  'No new orders yet.',
                  style: TextStyle(color: AppColors.muted),
                ),
              ),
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
  const SellerOrderCard({
    super.key,
    required this.order,
    this.showActions = false,
  });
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
              Text(
                '#${order.orderNumber} · ${order.customerName}',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                ),
              ),
              PayTag(order),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            order.itemsSummary,
            style: const TextStyle(color: AppColors.muted, fontSize: 12),
          ),
          const SizedBox(height: 2),
          Text(
            'Pickup ${formatPickupDate(order.pickupDate)} · ${order.pickupTime}',
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
          ),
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
                          borderRadius: BorderRadius.circular(22),
                        ),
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
                          borderRadius: BorderRadius.circular(22),
                        ),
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
  List<DateTime> get _days {
    final n = DateTime.now();
    return List.generate(5, (i) => DateTime(n.year, n.month, n.day + i));
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<SellerViewModel>().setMenuDate(_days.first);
    });
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SellerViewModel>();
    final store = vm.store;
    if (store == null) return _noStore(context);
    final days = _days;
    final matchingDay = days.indexWhere(
      (day) =>
          day.year == vm.menuDate.year &&
          day.month == vm.menuDate.month &&
          day.day == vm.menuDate.day,
    );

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
              days: days,
              selected: matchingDay < 0 ? 0 : matchingDay,
              onSelect: (i) => vm.setMenuDate(days[i]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 10, 24, 0),
              child: AppCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.access_time,
                      size: 18,
                      color: AppColors.ube,
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Order cutoff time',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () async {
                        final t = await showTimePicker(
                          context: context,
                          initialTime: store.cutoff,
                        );
                        if (t != null) vm.setCutoff(t);
                      },
                      child: Pill(
                        store.cutoffLabel,
                        bg: AppColors.ubeLight,
                        fg: AppColors.ube,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 10, 24, 6),
              child: AppButton(
                "Copy yesterday's menu",
                style: BtnStyle.outlined,
                onPressed: () async {
                  try {
                    final copied = await vm.copyPreviousDayMenu();
                    if (!context.mounted) return;
                    snack(
                      context,
                      copied
                          ? "Yesterday's menu copied."
                          : 'No menu was posted for the previous day.',
                    );
                  } catch (_) {
                    if (context.mounted) {
                      snack(context, 'Could not copy the menu. Try again.');
                    }
                  }
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 4),
              child: Row(
                children: const [
                  Expanded(
                    child: Text(
                      'ITEM',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: AppColors.muted,
                      ),
                    ),
                  ),
                  Text(
                    'PORTIONS',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: AppColors.muted,
                    ),
                  ),
                  SizedBox(width: 70),
                  Text(
                    'ON',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: AppColors.muted,
                    ),
                  ),
                  SizedBox(width: 14),
                ],
              ),
            ),
            Expanded(
              child: vm.items.isEmpty
                  ? const Center(
                      child: Text(
                        'No items for this date. Add an item or copy yesterday\'s menu.',
                        style: TextStyle(color: AppColors.muted),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
                      itemCount: vm.items.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 8),
                      itemBuilder: (_, i) {
                        final item = vm.items[i];
                        return AppCard(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          onTap: () =>
                              context.push('/seller/item?id=${item.id}'),
                          child: Row(
                            children: [
                              MenuPhoto(
                                data: item.photoData,
                                width: 46,
                                height: 46,
                                iconSize: 22,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13,
                                      ),
                                    ),
                                    Text(
                                      peso(item.price),
                                      style: const TextStyle(
                                        color: AppColors.muted,
                                        fontSize: 11,
                                      ),
                                    ),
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
                    child: AppButton(
                      'Add item',
                      icon: Icons.add,
                      style: BtnStyle.outlined,
                      onPressed: () => context.push('/seller/item'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: AppButton(
                      'Save menu',
                      onPressed: () => snack(context, 'Menu saved.'),
                    ),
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
  String? _nameError;
  String? _priceError;
  int _portions = 20;
  bool _available = true;
  MenuItem? _existing;
  XFile? _pickedPhoto;
  bool _removePhoto = false;
  bool _saving = false;
  bool _loaded = false;
  final _imagePicker = ImagePicker();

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

  Future<void> _pickPhoto() async {
    try {
      final photo = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 65,
        maxWidth: 960,
      );
      if (photo != null && mounted) {
        setState(() {
          _pickedPhoto = photo;
          _removePhoto = false;
        });
      }
    } catch (_) {
      if (mounted) {
        snack(context, 'Could not open your photos. Please try again.');
      }
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    final price = int.tryParse(_price.text.trim());
    final nameError = _name.text.trim().isEmpty ? 'Enter an item name' : null;
    final priceError = price == null || price <= 0
        ? 'Enter a valid price'
        : null;
    if (nameError != null || priceError != null) {
      setState(() {
        _nameError = nameError;
        _priceError = priceError;
      });
      return;
    }
    setState(() => _saving = true);
    try {
      await context.read<SellerViewModel>().saveItem(
        existing: _existing,
        name: _name.text.trim(),
        price: price!,
        description: _desc.text.trim(),
        portions: _portions,
        available: _available,
        photo: _pickedPhoto,
        removePhoto: _removePhoto,
      );
      if (mounted) context.pop();
    } catch (error) {
      if (mounted) {
        final message = error is ArgumentError
            ? error.message.toString()
            : 'Could not save the item. Check Firebase Storage and try again.';
        snack(context, message);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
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
                    alignment: Alignment.centerLeft,
                    child: CircleBack(),
                  ),
                  const SizedBox(height: 16),
                  ScreenTitle(editing ? 'Edit item' : 'Add item'),
                  const SizedBox(height: 16),
                  InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: _pickPhoto,
                    child: Container(
                      height: 120,
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.line, width: 1.5),
                      ),
                      child: _pickedPhoto != null
                          ? Image.file(
                              File(_pickedPhoto!.path),
                              width: double.infinity,
                              height: 120,
                              fit: BoxFit.cover,
                            )
                          : (!_removePhoto &&
                                (_existing?.photoData?.isNotEmpty ?? false))
                          ? MenuPhoto(
                              data: _existing!.photoData,
                              width: double.infinity,
                              height: 120,
                              iconSize: 38,
                              borderRadius: 0,
                            )
                          : const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.photo_camera_outlined,
                                  color: AppColors.ube,
                                ),
                                SizedBox(height: 6),
                                Text(
                                  'Add photo (optional)',
                                  style: TextStyle(
                                    color: AppColors.ube,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                  if (_pickedPhoto != null ||
                      (!_removePhoto &&
                          (_existing?.photoData?.isNotEmpty ?? false)))
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: () => setState(() {
                          _pickedPhoto = null;
                          _removePhoto = true;
                        }),
                        icon: const Icon(Icons.delete_outline, size: 18),
                        label: const Text('Remove photo'),
                      ),
                    ),
                  _label('Item name'),
                  TextField(
                    controller: _name,
                    textCapitalization: TextCapitalization.words,
                    onChanged: (value) => setState(() {
                      _nameError = value.trim().isEmpty
                          ? 'Enter an item name'
                          : null;
                    }),
                    decoration: InputDecoration(
                      hintText: 'e.g., Chicken Adobo',
                      errorText: _nameError,
                      errorBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: AppColors.red),
                      ),
                      focusedErrorBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: AppColors.red,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                  _label('Price (₱)'),
                  TextField(
                    controller: _price,
                    keyboardType: TextInputType.number,
                    onChanged: (value) => setState(() {
                      final price = int.tryParse(value.trim());
                      _priceError = price == null || price <= 0
                          ? 'Enter a valid price'
                          : null;
                    }),
                    decoration: InputDecoration(
                      hintText: '0',
                      errorText: _priceError,
                      errorBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: AppColors.red),
                      ),
                      focusedErrorBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: AppColors.red,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                  _label('Description (optional)'),
                  TextField(
                    controller: _desc,
                    decoration: const InputDecoration(
                      hintText: 'Short description',
                    ),
                  ),
                  const SizedBox(height: 14),
                  AppCard(
                    child: Row(
                      children: [
                        const Text(
                          'Daily portions',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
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
                        const Text(
                          'Available today',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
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
                          final ok = await _confirm(
                            context,
                            'Delete this item?',
                            '${_existing!.name} will be removed from your menu.',
                            'Delete',
                          );
                          if (ok) {
                            vm.deleteItem(_existing!);
                            if (context.mounted) context.pop();
                          }
                        },
                        child: const Text(
                          'Delete this item',
                          style: TextStyle(color: AppColors.red),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
              child: AppButton(
                _saving ? 'Saving item...' : 'Save item',
                onPressed: _saving ? null : _save,
              ),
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
                    color: _tab == i ? AppColors.ube : AppColors.line,
                  ),
                  labelStyle: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                    color: _tab == i ? Colors.white : AppColors.ink,
                  ),
                  onSelected: (_) => setState(() => _tab = i),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: list.isEmpty
                  ? const Center(
                      child: Text(
                        'Nothing here yet.',
                        style: TextStyle(color: AppColors.muted),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                      itemCount: list.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 10),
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
                    child: CircleBack(fallback: '/seller/orders'),
                  ),
                  const SizedBox(height: 14),
                  ScreenTitle('Order #${order.orderNumber}'),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      StatusPill(order.status),
                      const SizedBox(width: 8),
                      Text(
                        'Pickup ${formatPickupDate(order.pickupDate)} · ${order.pickupTime}',
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 12,
                        ),
                      ),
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
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              order.customerName,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              order.customerPhone,
                              style: const TextStyle(
                                color: AppColors.muted,
                                fontSize: 12,
                              ),
                            ),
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
                        const Text(
                          'ITEMS',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: AppColors.muted,
                          ),
                        ),
                        const SizedBox(height: 8),
                        for (final l in order.lines)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('${l.qty}× ${l.item.name}'),
                                Text(
                                  peso(l.total),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        if (order.note.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Note: ${order.note}',
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 12,
                            ),
                          ),
                        ],
                        const Divider(height: 20),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Total',
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                            Text(
                              peso(order.total),
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 20,
                                color: AppColors.ube,
                              ),
                            ),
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
                            const Text(
                              'PAYMENT',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: AppColors.muted,
                              ),
                            ),
                            order.paid
                                ? PayTag(order)
                                : Pill(
                                    '${order.paymentMethod.shortLabel} · Unpaid',
                                    bg: AppColors.calamansiSoft,
                                    fg: AppColors.calamansiText,
                                  ),
                          ],
                        ),
                        if (!order.paid && !closed) ...[
                          const SizedBox(height: 12),
                          AppButton(
                            'Mark as paid',
                            style: BtnStyle.outlined,
                            onPressed: () => vm.markPaid(order),
                          ),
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
                    AppButton(
                      'Accept order',
                      onPressed: () => vm.accept(order),
                    ),
                    const SizedBox(height: 10),
                    AppButton(
                      'Decline order',
                      style: BtnStyle.dangerOutlined,
                      onPressed: () async {
                        final ok = await _confirm(
                          context,
                          'Decline this order?',
                          'The portions return to stock and the customer is notified.',
                          'Decline',
                        );
                        if (ok) vm.decline(order);
                      },
                    ),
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
  final _imagePicker = ImagePicker();
  bool _cash = true;
  bool _online = true;
  bool _loaded = false;

  Future<void> _pickStorePhoto() async {
    try {
      final photo = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 60,
        maxWidth: 500,
      );
      if (photo == null || !mounted) return;
      await context.read<SellerViewModel>().saveStorePhoto(photo);
      if (mounted) snack(context, 'Store photo updated.');
    } catch (error) {
      if (mounted) {
        final message = error is ArgumentError
            ? error.message.toString()
            : 'Could not save the store photo. Please try again.';
        snack(context, message);
      }
    }
  }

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
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(child: ScreenTitle('Store settings')),
                      TextButton.icon(
                        onPressed: () {
                          context.read<AuthViewModel>().logout();
                          context.go('/login');
                        },
                        icon: const Icon(Icons.logout, size: 18),
                        label: const Text('Log out'),
                      ),
                    ],
                  ),
                  _label('Store photo'),
                  SizedBox(
                    height: 140,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        StorePhoto(
                          data: store.photoBase64,
                          url: store.photoUrl,
                          width: double.infinity,
                          height: 140,
                          iconSize: 48,
                          borderRadius: 18,
                        ),
                        Positioned(
                          right: 10,
                          bottom: 10,
                          child: IconButton.filled(
                            onPressed: _pickStorePhoto,
                            style: IconButton.styleFrom(
                              backgroundColor: AppColors.ube,
                              foregroundColor: Colors.white,
                            ),
                            icon: const Icon(Icons.camera_alt_outlined),
                          ),
                        ),
                      ],
                    ),
                  ),
                  _label('Store name'),
                  TextField(controller: _name),
                  _label('Pickup location'),
                  TextField(
                    controller: _location,
                    decoration: const InputDecoration(
                      suffixIcon: Icon(Icons.location_on_outlined),
                    ),
                  ),
                  _label('Accepted payments'),
                  _PayCheck(
                    label: 'Cash on pickup',
                    value: _cash,
                    onChanged: (v) => setState(() => _cash = v),
                  ),
                  const SizedBox(height: 8),
                  _PayCheck(
                    label: 'Online (GCash, Maya)',
                    value: _online,
                    onChanged: (v) => setState(() => _online = v),
                  ),
                  const SizedBox(height: 14),
                  AppCard(
                    color: AppColors.ubeLight,
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Store open for orders',
                            style: TextStyle(fontWeight: FontWeight.w800),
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
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
              child: Column(
                children: [
                  AppButton(
                    'Save changes',
                    onPressed: () {
                      if (_name.text.trim().isEmpty || !(_cash || _online)) {
                        snack(
                          context,
                          'Enter a store name and accept at least one payment.',
                        );
                        return;
                      }
                      vm.saveStore(
                        name: _name.text,
                        location: _location.text,
                        cash: _cash,
                        online: _online,
                      );
                      snack(context, 'Store updated.');
                    },
                  ),
                  const SizedBox(height: 10),
                  AppButton(
                    'Deactivate my store',
                    style: BtnStyle.dangerOutlined,
                    onPressed: () async {
                      final ok = await _confirm(
                        context,
                        'Deactivate your store?',
                        'Customers will no longer see it. You can reactivate it later from Store settings.',
                        'Deactivate',
                      );
                      if (ok) {
                        vm.deactivate();
                        if (context.mounted) context.go('/seller');
                      }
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
