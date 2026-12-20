import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../providers/customer_viewmodel.dart';
import '../../services/app_repository.dart';

// -------------------------------------------------------- 25 Report store
class ReportStoreScreen extends StatefulWidget {
  const ReportStoreScreen({super.key, required this.storeId});
  final String storeId;

  @override
  State<ReportStoreScreen> createState() => _ReportStoreScreenState();
}

class _ReportStoreScreenState extends State<ReportStoreScreen> {
  final _details = TextEditingController();
  String _reason = 'Fake or misleading store';

  static const _reasons = [
    'Fake or misleading store',
    'Wrong or unsafe food',
    'Abusive behavior',
    'Other',
  ];

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }
  
      void _submit(BuildContext context, String storeName) {
        context.read<AppRepository>().reportStore(
              storeId: widget.storeId,
              reason: _reason,
              details: _details.text.trim(),
            );
        snack(context,
            'Report sent for $storeName. Thank you for keeping Kalenderya safe.');
        context.pop();
      }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CustomerViewModel>();
    final store = vm.store(widget.storeId);
    final storeName = store?.name ?? 'Store';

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
                  const ScreenTitle('Report store'),
                  const SizedBox(height: 16),
                  AppCard(
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppColors.ubeLight,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.storefront_outlined,
                              color: AppColors.ube),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(storeName,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 14)),
                              const SizedBox(height: 2),
                              const Text(
                                'Reports go to the developer for review.',
                                style: TextStyle(
                                    color: AppColors.muted, fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text('What is wrong?',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.muted)),
                  const SizedBox(height: 8),
                  for (final r in _reasons)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: AppCard(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        onTap: () => setState(() => _reason = r),
                        child: Row(
                          children: [
                            Container(
                              width: 20,
                              height: 20,
                              margin: const EdgeInsets.symmetric(horizontal: 8),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: _reason == r
                                      ? AppColors.ube
                                      : AppColors.muted,
                                  width: 2,
                                ),
                              ),
                              child: _reason == r
                                  ? Center(
                                      child: Container(
                                        width: 10,
                                        height: 10,
                                        decoration: const BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: AppColors.ube,
                                        ),
                                      ),
                                    )
                                  : null,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(r,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13)),
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 14),
                  const Text('Details (optional)',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.muted)),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _details,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      hintText: 'Tell us what happened',
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
              child: AppButton(
                'Send report',
                onPressed: () => _submit(context, storeName),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// -------------------------------------------------------- 29 No internet
class OfflineScreen extends StatefulWidget {
  const OfflineScreen({super.key});

  @override
  State<OfflineScreen> createState() => _OfflineScreenState();
}

class _OfflineScreenState extends State<OfflineScreen> {
  bool _checking = false;

  Future<void> _retry() async {
    setState(() => _checking = true);
    await Future.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;
    setState(() => _checking = false);
    if (context.read<AppRepository>().online) {
      context.pop();
    } else {
      snack(context, 'Still offline. Please check your connection.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
              color: AppColors.ink,
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.wifi_off, color: Colors.white, size: 14),
                  SizedBox(width: 8),
                  Text('You are offline',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w700)),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Spacer(),
                    Container(
                      width: 96,
                      height: 96,
                      decoration: const BoxDecoration(
                        color: AppColors.ubeLight,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.wifi_off,
                          size: 44, color: AppColors.ube),
                    ),
                    const SizedBox(height: 24),
                    const Text('No internet connection',
                        style: TextStyle(
                            fontSize: 20, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    const Text(
                      'Check your Wi-Fi or mobile data and try again.\nNew reservations cannot be placed right now.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.muted, fontSize: 13),
                    ),
                    const Spacer(),
                    AppButton(
                      _checking ? 'Checking…' : 'Try again',
                      onPressed: _checking ? null : _retry,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
