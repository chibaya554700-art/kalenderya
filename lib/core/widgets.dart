import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../providers/auth_viewmodel.dart';
import '../providers/orders_viewmodel.dart';
import 'theme.dart';

// ------------------------------------------------------------- helpers
String peso(num v) => '₱${v.toStringAsFixed(0)}';

const _dayNames = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];
const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

String dateLabel(DateTime d) {
  final n = _dayNames[d.weekday - 1];
  return '${n[0]}${n.substring(1).toLowerCase()}, ${_months[d.month - 1]} ${d.day}';
}

void snack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

// --------------------------------------------------------------- cards
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.onTap,
    this.color,
    this.border,
  });

  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final Color? color;
  final BoxBorder? border;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(18);
    return Container(
      decoration: BoxDecoration(
        color: color ?? Colors.white,
        borderRadius: radius,
        border: border,
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F1B1635),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------- buttons
enum BtnStyle { filled, outlined, yellow, danger, dangerOutlined }

class AppButton extends StatelessWidget {
  const AppButton(
    this.label, {
    super.key,
    required this.onPressed,
    this.style = BtnStyle.filled,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final BtnStyle style;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(26),
    );
    const textStyle = TextStyle(fontSize: 15, fontWeight: FontWeight.w700);
    final child = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[Icon(icon, size: 18), const SizedBox(width: 8)],
        Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
      ],
    );

    Widget button;
    switch (style) {
      case BtnStyle.outlined:
      case BtnStyle.dangerOutlined:
        final c = style == BtnStyle.outlined ? AppColors.ube : AppColors.red;
        button = OutlinedButton(
          onPressed: onPressed,
          style: OutlinedButton.styleFrom(
            foregroundColor: c,
            side: BorderSide(color: c, width: 1.5),
            shape: shape,
            textStyle: textStyle,
            backgroundColor: Colors.white,
          ),
          child: child,
        );
      default:
        final bg = switch (style) {
          BtnStyle.yellow => AppColors.calamansi,
          BtnStyle.danger => AppColors.red,
          _ => AppColors.ube,
        };
        final fg = style == BtnStyle.yellow ? AppColors.ink : Colors.white;
        button = FilledButton(
          onPressed: onPressed,
          style: FilledButton.styleFrom(
            backgroundColor: bg,
            foregroundColor: fg,
            disabledBackgroundColor: const Color(0xFFD9D3EA),
            disabledForegroundColor: Colors.white,
            shape: shape,
            textStyle: textStyle,
          ),
          child: child,
        );
    }
    return SizedBox(width: double.infinity, height: 52, child: button);
  }
}

// -------------------------------------------------------------- badges
class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, required this.bg, required this.fg});
  final String text;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w700),
      ),
    );
  }
}

/// Green = portions left, yellow = almost sold out, gray = closed.
class PortionBadge extends StatelessWidget {
  const PortionBadge({super.key, required this.left, this.closed = false});
  final int left;
  final bool closed;

  @override
  Widget build(BuildContext context) {
    if (closed) {
      return const Pill('Closed', bg: AppColors.grayChip, fg: AppColors.muted);
    }
    if (left <= 0) {
      return const Pill('Sold out', bg: AppColors.redSoft, fg: AppColors.red);
    }
    if (left <= 5) {
      return Pill(
        '$left left',
        bg: AppColors.calamansiSoft,
        fg: AppColors.calamansiText,
      );
    }
    return Pill('$left left', bg: AppColors.greenSoft, fg: AppColors.green);
  }
}

class StatusPill extends StatelessWidget {
  const StatusPill(this.status, {super.key});
  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (status) {
      OrderStatus.pending => (AppColors.grayChip, AppColors.muted),
      OrderStatus.confirmed => (AppColors.ubeLight, AppColors.ube),
      OrderStatus.preparing => (
        AppColors.calamansiSoft,
        AppColors.calamansiText,
      ),
      OrderStatus.ready => (AppColors.greenSoft, AppColors.green),
      OrderStatus.completed => (AppColors.greenSoft, AppColors.green),
      OrderStatus.cancelled => (AppColors.redSoft, AppColors.red),
      OrderStatus.declined => (AppColors.redSoft, AppColors.red),
    };
    return Pill(status.label, bg: bg, fg: fg);
  }
}

class RatingLabel extends StatelessWidget {
  const RatingLabel({super.key, required this.summary});

  final RatingSummary? summary;

  @override
  Widget build(BuildContext context) {
    final value = summary;
    if (value == null) return const SizedBox.shrink();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          Icons.star_rounded,
          size: 15,
          color: AppColors.calamansiText,
        ),
        const SizedBox(width: 2),
        Text(
          '${value.average.toStringAsFixed(1)} (${value.count})',
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}

class PayTag extends StatelessWidget {
  const PayTag(this.order, {super.key});
  final Order order;

  @override
  Widget build(BuildContext context) {
    if (order.paid) {
      return Pill(
        'Paid · ${order.paymentMethod.shortLabel}',
        bg: AppColors.greenSoft,
        fg: AppColors.green,
      );
    }
    return Pill(
      order.paymentMethod.isOnline ? 'Awaiting payment' : 'Pay at pickup',
      bg: AppColors.grayChip,
      fg: AppColors.muted,
    );
  }
}

// -------------------------------------------------------- small widgets
class FoodIcon extends StatelessWidget {
  const FoodIcon({super.key, this.size = 56});
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.ubeLight,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(
        Icons.rice_bowl_outlined,
        size: size * 0.5,
        color: const Color(0xFF8E7BCB),
      ),
    );
  }
}

class MenuPhoto extends StatelessWidget {
  const MenuPhoto({
    super.key,
    required this.data,
    this.width = 60,
    this.height = 60,
    this.iconSize = 30,
    this.borderRadius = 14,
  });

  final String? data;
  final double width;
  final double height;
  final double iconSize;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    Widget placeholder() => Container(
      width: width,
      height: height,
      color: AppColors.ubeLight,
      alignment: Alignment.center,
      child: Icon(
        Icons.rice_bowl_outlined,
        size: iconSize,
        color: const Color(0xFF8E7BCB),
      ),
    );

    final imageData = data;
    return SizedBox(
      width: width,
      height: height,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: imageData == null || imageData.isEmpty
            ? placeholder()
            : Image.memory(
                base64Decode(imageData),
                width: width,
                height: height,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => placeholder(),
              ),
      ),
    );
  }
}

class StorePhoto extends StatelessWidget {
  const StorePhoto({
    super.key,
    this.data,
    this.url,
    this.width = 60,
    this.height = 60,
    this.iconSize = 30,
    this.borderRadius = 0,
    this.placeholderIcon = Icons.rice_bowl_outlined,
  });

  final String? data;
  final String? url;
  final double width;
  final double height;
  final double iconSize;
  final double borderRadius;
  final IconData placeholderIcon;

  @override
  Widget build(BuildContext context) {
    Widget placeholder() => Container(
      width: width,
      height: height,
      color: AppColors.ubeLight,
      alignment: Alignment.center,
      child: Icon(
        placeholderIcon,
        size: iconSize,
        color: const Color(0xFF8E7BCB),
      ),
    );

    final imageUrl = url;
    if (imageUrl != null && imageUrl.isNotEmpty) {
      return SizedBox(
        width: width,
        height: height,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(borderRadius),
          child: Image.network(
            imageUrl,
            width: width,
            height: height,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => placeholder(),
          ),
        ),
      );
    }

    final imageData = data;
    if (imageData == null || imageData.isEmpty) return placeholder();

    try {
      return SizedBox(
        width: width,
        height: height,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(borderRadius),
          child: Image.memory(
            base64Decode(imageData),
            width: width,
            height: height,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => placeholder(),
          ),
        ),
      );
    } on FormatException {
      return placeholder();
    }
  }
}

class CircleBack extends StatelessWidget {
  const CircleBack({super.key, this.fallback = '/home'});
  final String fallback;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 1,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () => context.canPop() ? context.pop() : context.go(fallback),
        child: const SizedBox(
          width: 40,
          height: 40,
          child: Icon(Icons.chevron_left, color: AppColors.ink),
        ),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.action, this.onAction});
  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        if (action != null)
          GestureDetector(
            onTap: onAction,
            child: Text(
              action!,
              style: const TextStyle(
                color: AppColors.ube,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ),
      ],
    );
  }
}

class QtyStepper extends StatelessWidget {
  const QtyStepper({
    super.key,
    required this.qty,
    required this.onChanged,
    this.max,
    this.min = 0,
  });

  final int qty;
  final int? max;
  final int min;
  final ValueChanged<int> onChanged;

  Widget _btn(IconData icon, bool enabled, VoidCallback onTap) {
    return InkWell(
      customBorder: const CircleBorder(),
      onTap: enabled ? onTap : null,
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white,
          border: Border.all(color: AppColors.line),
        ),
        child: Icon(
          icon,
          size: 16,
          color: enabled ? AppColors.ube : AppColors.line,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _btn(Icons.remove, qty > min, () => onChanged(qty - 1)),
        SizedBox(
          width: 34,
          child: Center(
            child: Text(
              '$qty',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
            ),
          ),
        ),
        _btn(Icons.add, max == null || qty < max!, () => onChanged(qty + 1)),
      ],
    );
  }
}

class DayChips extends StatelessWidget {
  const DayChips({
    super.key,
    required this.days,
    required this.selected,
    required this.onSelect,
  });

  final List<DateTime> days;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 78,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        itemCount: days.length,
        separatorBuilder: (context, index) => const SizedBox(width: 10),
        itemBuilder: (_, i) {
          final d = days[i];
          final sel = i == selected;
          final fg = sel ? Colors.white : AppColors.ink;
          final sub = sel ? const Color(0xCCFFFFFF) : AppColors.muted;
          return GestureDetector(
            onTap: () => onSelect(i),
            child: Container(
              width: 58,
              decoration: BoxDecoration(
                color: sel ? AppColors.ube : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: sel ? AppColors.ube : AppColors.line),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    i == 0 ? 'TODAY' : _dayNames[d.weekday - 1],
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      color: sub,
                    ),
                  ),
                  Text(
                    '${d.day}',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: fg,
                    ),
                  ),
                  Text(
                    _months[d.month - 1],
                    style: TextStyle(fontSize: 10, color: sub),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Notification bell (with unread dot) + profile avatar for the purple headers.
class HeaderActions extends StatelessWidget {
  const HeaderActions({super.key});

  @override
  Widget build(BuildContext context) {
    final unread = context.watch<OrdersViewModel>().unread;
    final auth = context.watch<AuthViewModel>();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: () => context.push('/notifications'),
          child: Stack(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0x33FFFFFF),
                ),
                child: const Icon(
                  Icons.notifications_none,
                  color: Colors.white,
                ),
              ),
              if (unread > 0)
                Positioned(
                  right: 10,
                  top: 9,
                  child: Container(
                    width: 9,
                    height: 9,
                    decoration: const BoxDecoration(
                      color: AppColors.red,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        GestureDetector(
          onTap: () => context.go(
            auth.role == AccountRole.seller ? '/seller/store' : '/profile',
          ),
          child: CircleAvatar(
            radius: 20,
            backgroundColor: AppColors.calamansi,
            child: Text(
              auth.initials,
              style: const TextStyle(
                color: AppColors.ink,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Purple rounded header used by Customer Home and Seller Home.
class PurpleHeader extends StatelessWidget {
  const PurpleHeader({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        24,
        MediaQuery.of(context).padding.top + 16,
        24,
        24,
      ),
      decoration: const BoxDecoration(
        color: AppColors.ube,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      child: child,
    );
  }
}

class ScreenTitle extends StatelessWidget {
  const ScreenTitle(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
  );
}

// ---------------------------------------------------- Screen 27 dialog
Future<void> showStockChangedDialog(BuildContext context, List<String> names) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      icon: const CircleAvatar(
        radius: 24,
        backgroundColor: AppColors.calamansiSoft,
        child: Icon(Icons.info_outline, color: AppColors.calamansiText),
      ),
      title: const Text(
        'Some items just sold out',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
      ),
      content: Text(
        '${names.join(', ')} ${names.length == 1 ? 'is' : 'are'} no longer available. We updated your cart. Please review it.',
        textAlign: TextAlign.center,
        style: const TextStyle(color: AppColors.muted, fontSize: 13),
      ),
      actionsAlignment: MainAxisAlignment.center,
      actionsOverflowDirection: VerticalDirection.down,
      actions: [
        AppButton(
          'Review my cart',
          onPressed: () {
            Navigator.of(ctx).pop();
            context.go('/cart');
          },
        ),
        TextButton(
          onPressed: () {
            Navigator.of(ctx).pop();
            context.go('/home');
          },
          child: const Text('Back to menu'),
        ),
      ],
    ),
  );
}

// ------------------------------------------------- Screen 28 skeleton
class _Bone extends StatelessWidget {
  const _Bone({required this.h, this.w, this.r = 14});
  final double h;
  final double? w;
  final double r;

  @override
  Widget build(BuildContext context) => Container(
    height: h,
    width: w,
    decoration: BoxDecoration(
      color: const Color(0xFFE9E5F3),
      borderRadius: BorderRadius.circular(r),
    ),
  );
}

class SkeletonView extends StatelessWidget {
  const SkeletonView({super.key});

  @override
  Widget build(BuildContext context) {
    final cardW = (MediaQuery.of(context).size.width - 60) / 2;
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(24),
      children: [
        const _Bone(h: 16, w: 120, r: 8),
        const SizedBox(height: 16),
        const _Bone(h: 48, r: 24),
        const SizedBox(height: 14),
        const Row(
          children: [
            _Bone(h: 32, w: 60, r: 16),
            SizedBox(width: 8),
            _Bone(h: 32, w: 60, r: 16),
            SizedBox(width: 8),
            _Bone(h: 32, w: 60, r: 16),
          ],
        ),
        const SizedBox(height: 18),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (var i = 0; i < 4; i++) _Bone(h: 170, w: cardW, r: 18),
          ],
        ),
      ],
    );
  }
}
