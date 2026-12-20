import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../providers/customer_viewmodel.dart';

// ------------------------------------------------------ 25 Report store
class ReportStoreScreen extends StatefulWidget {
  const ReportStoreScreen({super.key, required this.storeId});
  final String storeId;

  @override
  State<ReportStoreScreen> createState() => _ReportStoreScreenState();
}

class _ReportStoreScreenState extends State<ReportStoreScreen> {
  static const _reasons = [
    'Fake or misleading store',
    'Wrong or unsafe food',
    'Abusive behavior',
    'Other',
  ];

  String _reason = _reasons.first;
  final _details = TextEditingController();

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.read<CustomerViewModel>();
    final store = vm.store(widget.storeId);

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
                  const ScreenTitle('Report store'),
                  const SizedBox(height: 14),
                  AppCard(
                    child: Row(
                      children: [
                        const FoodIcon(size: 42),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(store?.name ?? 'Store',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w800)),
                              const Text('Reports go to the developer for review.',
                                  style: TextStyle(
                                      color: AppColors.muted, fontSize: 11)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text('What is wrong?',
                      style: TextStyle(
                          fontWeight: FontWeight.w800, fontSize: 14)),
                  const SizedBox(height: 8),
                  for (final r in _reasons)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: AppCard(
                        onTap: () => setState(() => _reason = r),
                        border: Border.all(
                            color: _reason == r
                                ? AppColors.ube
                                : Colors.transparent,
                            width: 1.5),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(r,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13)),
                            ),
                            Icon(
                              _reason == r
                                  ? Icons.radio_button_checked
                                  : Icons.radio_button_off,
                              color:
                                  _reason == r ? AppColors.ube : AppColors.line,
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 8),
                  const Text('Details (optional)',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.muted)),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _details,
                    maxLines: 4,
                    decoration:
                        const InputDecoration(hintText: 'Tell us what happened'),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
              child: AppButton('Send report', onPressed: () {
                vm.reportStore(
                  storeId: widget.storeId,
                  reason: _reason,
                  details: _details.text.trim(),
                );
                final messenger = ScaffoldMessenger.of(context);
                context.pop();
                messenger.showSnackBar(const SnackBar(
                    content: Text('Report sent. Thank you for helping.')));
              }),
            ),
          ],
        ),
      ),
    );
  }
}

// -------------------------------------------------------- 29 No internet
class OfflineScreen extends StatelessWidget {
  const OfflineScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: AppColors.ink,
            padding: EdgeInsets.fromLTRB(
                16, MediaQuery.of(context).padding.top + 8, 16, 8),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.wifi_off, size: 14, color: Colors.white),
                SizedBox(width: 6),
                Text('You are offline',
                    style: TextStyle(color: Colors.white, fontSize: 12)),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Spacer(),
                  Container(
                    width: 96,
                    height: 96,
                    decoration: const BoxDecoration(
                        color: AppColors.ubeLight, shape: BoxShape.circle),
                    child: const Icon(Icons.wifi_off_rounded,
                        size: 44, color: AppColors.ube),
                  ),
                  const SizedBox(height: 18),
                  const Text('No internet connection',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  const Text(
                      'Check your Wi-Fi or mobile data and try again. New reservations cannot be placed right now.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.muted, fontSize: 13)),
                  const Spacer(),
                  SafeArea(
                    top: false,
                    child: AppButton('Try again', onPressed: () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go('/home');
                      }
                    }),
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