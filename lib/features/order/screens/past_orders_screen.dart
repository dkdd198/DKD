import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/status_badge.dart';
import '../models/order_model.dart';
import '../providers/order_provider.dart';

// Active = not yet done; History = finished
bool _isActive(OrderModel o) => isActiveStatus(o.status);

class PastOrdersScreen extends ConsumerStatefulWidget {
  const PastOrdersScreen({super.key});

  @override
  ConsumerState<PastOrdersScreen> createState() => _PastOrdersScreenState();
}

class _PastOrdersScreenState extends ConsumerState<PastOrdersScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
    _tab.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    final ordersAsync = ref.watch(pastOrdersProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: ordersAsync.when(
        loading: () =>
            const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (orders) {
          final active =
              orders.where(_isActive).toList();
          final history =
              orders.where((o) => !_isActive(o)).toList();

          return Column(
            children: [
              // ── Header ────────────────────────────────────────────
              Container(
                color: AppColors.surface,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding:
                          EdgeInsets.fromLTRB(24, top + 16, 24, 0),
                      child: Text(
                        'My Deliveries',
                        style: GoogleFonts.outfit(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Tab row
                    Row(
                      children: [
                        Expanded(
                          child: _TabBtn(
                            label: 'Active',
                            count: active.length,
                            isActive: _tab.index == 0,
                            onTap: () => _tab.animateTo(0),
                          ),
                        ),
                        Expanded(
                          child: _TabBtn(
                            label: 'History',
                            count: history.length,
                            isActive: _tab.index == 1,
                            onTap: () => _tab.animateTo(1),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // ── Content ───────────────────────────────────────────
              Expanded(
                child: TabBarView(
                  controller: _tab,
                  children: [
                    _OrderList(
                      orders: active,
                      emptyIcon: Icons.local_shipping_outlined,
                      emptyTitle: 'No active deliveries',
                      emptyBody:
                          'Deliveries you place will appear here while they\'re on the way.',
                      showCta: true,
                    ),
                    _OrderList(
                      orders: history,
                      emptyIcon: Icons.inbox_outlined,
                      emptyTitle: 'No past deliveries',
                      emptyBody:
                          'Your completed and cancelled deliveries will show up here.',
                      showCta: false,
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ── Tab button ────────────────────────────────────────────────────────────────

class _TabBtn extends StatelessWidget {
  final String label;
  final int count;
  final bool isActive;
  final VoidCallback onTap;

  const _TabBtn({
    required this.label,
    required this.count,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: isActive ? AppColors.orange : Colors.transparent,
              width: 2,
            ),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              label,
              style: GoogleFonts.outfit(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: isActive ? AppColors.orange : AppColors.textHint,
              ),
            ),
            if (count > 0) ...[
              const SizedBox(width: 6),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: isActive
                      ? AppColors.orangeLight
                      : AppColors.muted,
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Text(
                  '$count',
                  style: GoogleFonts.dmSans(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: isActive ? AppColors.orange : AppColors.textHint,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Order list ────────────────────────────────────────────────────────────────

class _OrderList extends StatelessWidget {
  final List<OrderModel> orders;
  final IconData emptyIcon;
  final String emptyTitle;
  final String emptyBody;
  final bool showCta;

  const _OrderList({
    required this.orders,
    required this.emptyIcon,
    required this.emptyTitle,
    required this.emptyBody,
    required this.showCta,
  });

  @override
  Widget build(BuildContext context) {
    if (orders.isEmpty) {
      return _EmptyState(
        icon: emptyIcon,
        title: emptyTitle,
        body: emptyBody,
        showCta: showCta,
      );
    }

    // Group by date
    final groups = <String, List<OrderModel>>{};
    for (final o in orders) {
      final key = _dateLabel(o.createdAt);
      (groups[key] ??= []).add(o);
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
      children: [
        for (final entry in groups.entries) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              entry.key.toUpperCase(),
              style: GoogleFonts.outfit(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.textHint,
                letterSpacing: 1.2,
              ),
            ),
          ),
          ...entry.value.map((o) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _DeliveryRow(order: o),
              )),
          const SizedBox(height: 8),
        ],
      ],
    );
  }

  // Figma always shows the literal date ("10 JUN 2026") — no Today/Yesterday.
  String _dateLabel(DateTime dt) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
  }
}

// ── Delivery row card ─────────────────────────────────────────────────────────

class _DeliveryRow extends StatelessWidget {
  final OrderModel order;
  const _DeliveryRow({required this.order});

  @override
  Widget build(BuildContext context) {
    final pickupShort = order.pickup.address.split(',').first.trim();
    final dropoffShort = order.dropoff.address.split(',').first.trim();

    return GestureDetector(
      onTap: () => context.push('/order/${order.id}'),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            // Top row: badge + price
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                StatusBadge(status: order.status, small: true),
                Text(
                  'GH₵ ${order.estimatedFare.toStringAsFixed(2)}',
                  style: GoogleFonts.outfit(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Route stops (address + contact per stop)
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _RowStop(
                        dotColor: AppColors.success,
                        address: pickupShort,
                        location: order.pickup,
                      ),
                      Container(
                        width: 1,
                        height: 12,
                        color: AppColors.border,
                        margin: const EdgeInsets.only(
                            left: 3.5, top: 3, bottom: 3),
                      ),
                      _RowStop(
                        dotColor: AppColors.orange,
                        address: dropoffShort,
                        location: order.dropoff,
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right,
                    size: 18, color: AppColors.textPlaceholder),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── Empty state ───────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;
  final bool showCta;

  const _EmptyState({
    required this.icon,
    required this.title,
    required this.body,
    required this.showCta,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppColors.muted,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Icon(icon, size: 36, color: AppColors.textPlaceholder),
            ),
            const SizedBox(height: 20),
            Text(
              title,
              style: GoogleFonts.outfit(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              body,
              style: GoogleFonts.dmSans(
                  fontSize: 13,
                  color: AppColors.textHint,
                  height: 1.5),
              textAlign: TextAlign.center,
            ),
            if (showCta) ...[
              const SizedBox(height: 28),
              GestureDetector(
                onTap: () => context.push('/order/new'),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 24, vertical: 14),
                  decoration: BoxDecoration(
                    color: AppColors.orange,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.orange.withValues(alpha: 0.3),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Text(
                    'Request a Delivery',
                    style: GoogleFonts.outfit(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Row stop (dot + address + contact line) ───────────────────────────────────

class _RowStop extends StatelessWidget {
  final Color dotColor;
  final String address;
  final OrderLocation location;

  const _RowStop({
    required this.dotColor,
    required this.address,
    required this.location,
  });

  @override
  Widget build(BuildContext context) {
    final name = location.contactName;
    final phone = location.contactPhone;
    final hasContact = (name != null && name.isNotEmpty) ||
        (phone != null && phone.isNotEmpty);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Container(
            width: 8,
            height: 8,
            decoration:
                BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                address,
                style: GoogleFonts.dmSans(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              if (hasContact)
                Text(
                  [
                    if (name != null && name.isNotEmpty) name,
                    if (phone != null && phone.isNotEmpty) '+233 $phone',
                  ].join(' · '),
                  style: GoogleFonts.dmSans(
                      fontSize: 12, color: AppColors.textMuted),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
            ],
          ),
        ),
      ],
    );
  }
}
