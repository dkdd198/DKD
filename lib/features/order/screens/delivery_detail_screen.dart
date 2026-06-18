import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/status_badge.dart';
import '../models/order_model.dart';
import '../providers/order_provider.dart';

class DeliveryDetailScreen extends ConsumerStatefulWidget {
  final String orderId;
  const DeliveryDetailScreen({super.key, required this.orderId});

  @override
  ConsumerState<DeliveryDetailScreen> createState() =>
      _DeliveryDetailScreenState();
}

class _DeliveryDetailScreenState extends ConsumerState<DeliveryDetailScreen> {
  int _userRating = 0;
  bool _rated = false;

  // Pop back if there is history; otherwise (e.g. arrived here via
  // context.go after placing an order) return to the app's Home tab.
  void _goBack() {
    context.canPop() ? context.pop() : context.go(AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
    final ordersAsync = ref.watch(pastOrdersProvider);
    final top = MediaQuery.of(context).padding.top;

    return BackButtonListener(
      onBackButtonPressed: () async {
        _goBack();
        return true;
      },
      child: _buildBody(ordersAsync, top),
    );
  }

  Widget _buildBody(AsyncValue<List<OrderModel>> ordersAsync, double top) {
    return ordersAsync.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(
        body: Center(child: Text('Error: $e')),
      ),
      data: (orders) {
        final order =
            orders.cast<OrderModel?>().firstWhere(
                  (o) => o?.id == widget.orderId,
                  orElse: () => null,
                );

        if (order == null) {
          return Scaffold(
            backgroundColor: AppColors.background,
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.inbox_outlined,
                      size: 56, color: AppColors.textHint),
                  const SizedBox(height: 16),
                  Text('Delivery not found',
                      style: GoogleFonts.outfit(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary)),
                  const SizedBox(height: 16),
                  TextButton(
                    onPressed: _goBack,
                    child: const Text('Go back'),
                  ),
                ],
              ),
            ),
          );
        }

        final timeline = _buildTimeline(order);
        final isDelivered = normaliseStatus(order.status) == 'delivered';

        return Scaffold(
          backgroundColor: AppColors.background,
          body: Column(
            children: [
              // ── Header ──────────────────────────────────────────────────
              Container(
                color: AppColors.surface,
                padding: EdgeInsets.fromLTRB(24, top + 16, 24, 16),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: _goBack,
                      child: Transform.translate(
                        offset: const Offset(-8, 0),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.muted,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.arrow_back,
                              size: 20, color: AppColors.textSecondary),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Delivery Details',
                            style: GoogleFonts.outfit(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            _formatDate(order.createdAt),
                            style: GoogleFonts.dmSans(
                                fontSize: 12, color: AppColors.textHint),
                          ),
                        ],
                      ),
                    ),
                    StatusBadge(status: order.status, small: true),
                  ],
                ),
              ),

              // ── Body ────────────────────────────────────────────────────
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
                  child: Column(
                    children: [
                      // Route card — label → name → phone → address per stop
                      _Card(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _RouteStop(
                              dotColor: AppColors.success,
                              label: 'PICKUP',
                              location: order.pickup,
                            ),
                            // Connector aligned under the 12px dot's center
                            Container(
                              width: 1,
                              height: 22,
                              margin: const EdgeInsets.only(left: 5.5,
                                  top: 4, bottom: 4),
                              color: AppColors.border,
                            ),
                            _RouteStop(
                              dotColor: AppColors.orange,
                              label: 'DROPOFF',
                              location: order.dropoff,
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 12),

                      // Package info (if description exists)
                      if (order.packageDescription != null ||
                          order.notes != null)
                        _Card(
                          child: Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: AppColors.orangeLight,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(Icons.inventory_2_outlined,
                                    size: 20, color: AppColors.orange),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (order.packageDescription != null)
                                      Text(
                                        order.packageDescription!,
                                        style: GoogleFonts.outfit(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.textPrimary),
                                      ),
                                    if (order.notes != null)
                                      Text(
                                        '"${order.notes}"',
                                        style: GoogleFonts.dmSans(
                                            fontSize: 12,
                                            color: AppColors.textMuted),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),

                      if (order.packageDescription != null ||
                          order.notes != null)
                        const SizedBox(height: 12),

                      // Price breakdown
                      _Card(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Price breakdown',
                              style: GoogleFonts.outfit(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('Delivery fee',
                                    style: GoogleFonts.outfit(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textPrimary)),
                                Text(
                                  'GH₵ ${(order.actualFare ?? order.estimatedFare).toStringAsFixed(2)}',
                                  style: GoogleFonts.outfit(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.orange),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 12),

                      // Rider info (if assigned)
                      if (order.driverName != null)
                        _Card(
                          child: Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: AppColors.orangeLight,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Center(
                                    child: Text('🏍',
                                        style: TextStyle(fontSize: 20))),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Rider',
                                        style: GoogleFonts.dmSans(
                                            fontSize: 11,
                                            color: AppColors.textHint)),
                                    Text(
                                      order.driverName!,
                                      style: GoogleFonts.outfit(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.textPrimary),
                                    ),
                                    if (order.driverPhone != null)
                                      Text(order.driverPhone!,
                                          style: GoogleFonts.dmSans(
                                              fontSize: 12,
                                              color: AppColors.textHint)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),

                      if (order.driverName != null) const SizedBox(height: 12),

                      // Timeline
                      _Card(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Delivery timeline',
                              style: GoogleFonts.outfit(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary),
                            ),
                            const SizedBox(height: 16),
                            ...List.generate(timeline.length, (i) {
                              final step = timeline[i];
                              final isLast = i == timeline.length - 1;
                              return _TimelineRow(
                                  step: step, showLine: !isLast);
                            }),
                          ],
                        ),
                      ),

                      // Star rating (delivered only)
                      if (isDelivered) ...[
                        const SizedBox(height: 12),
                        _Card(
                          child: Column(
                            children: [
                              Text(
                                'Rate this delivery',
                                style: GoogleFonts.outfit(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary),
                              ),
                              const SizedBox(height: 12),
                              if (_rated) ...[
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: List.generate(
                                      5,
                                      (i) => Icon(
                                            i < _userRating
                                                ? Icons.star_rounded
                                                : Icons.star_outline_rounded,
                                            color: i < _userRating
                                                ? const Color(0xFFF59E0B)
                                                : AppColors.border,
                                            size: 32,
                                          )),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  _userRating == 5
                                      ? 'Excellent! Thank you 🎉'
                                      : _userRating >= 4
                                          ? 'Great, thanks!'
                                          : _userRating >= 3
                                              ? 'Thanks for your feedback'
                                              : "We'll work to improve",
                                  style: GoogleFonts.dmSans(
                                      fontSize: 13,
                                      color: AppColors.textMuted),
                                ),
                              ] else ...[
                                Text(
                                  'How was your experience?',
                                  style: GoogleFonts.dmSans(
                                      fontSize: 13, color: AppColors.textHint),
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: List.generate(
                                    5,
                                    (i) => GestureDetector(
                                      onTap: () => setState(() {
                                        _userRating = i + 1;
                                        _rated = true;
                                      }),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 4),
                                        child: Icon(
                                          i < _userRating
                                              ? Icons.star_rounded
                                              : Icons.star_outline_rounded,
                                          color: i < _userRating
                                              ? const Color(0xFFF59E0B)
                                              : AppColors.border,
                                          size: 36,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],

                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  String _formatDate(DateTime dt) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
  }

  List<_TimelineStep> _buildTimeline(OrderModel order) {
    final status = normaliseStatus(order.status);
    final steps = [
      _TimelineStep(
        label: 'Order Placed',
        sublabel: 'Your request was received',
        time: _formatTime(order.createdAt),
        state: _StepState.completed,
      ),
      _TimelineStep(
        label: 'Assigned',
        sublabel: 'A rider has been matched',
        time: order.acceptedAt != null ? _formatTime(order.acceptedAt!) : null,
        state: ['assigned', 'in_transit', 'delivered'].contains(status)
            ? (status == 'assigned'
                ? _StepState.current
                : _StepState.completed)
            : _StepState.upcoming,
      ),
      _TimelineStep(
        label: 'Picked Up',
        sublabel: 'Package collected from sender',
        state: ['in_transit', 'delivered'].contains(status)
            ? (status == 'in_transit'
                ? _StepState.current
                : _StepState.completed)
            : _StepState.upcoming,
      ),
      _TimelineStep(
        label: 'In Transit',
        sublabel: 'On the way to recipient',
        state: status == 'in_transit'
            ? _StepState.current
            : status == 'delivered'
                ? _StepState.completed
                : _StepState.upcoming,
      ),
      _TimelineStep(
        label: 'Delivered',
        sublabel: 'Package successfully delivered',
        time:
            order.deliveredAt != null ? _formatTime(order.deliveredAt!) : null,
        state: status == 'delivered'
            ? _StepState.completed
            : _StepState.upcoming,
      ),
    ];

    // Pending: only first step is current
    if (status == 'pending') {
      steps[0] = _TimelineStep(
          label: steps[0].label,
          sublabel: steps[0].sublabel,
          time: steps[0].time,
          state: _StepState.current);
    }

    return steps;
  }

  String _formatTime(DateTime dt) {
    final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final m = dt.minute.toString().padLeft(2, '0');
    final ampm = dt.hour >= 12 ? 'PM' : 'AM';
    return '$h:$m $ampm';
  }
}

// ── Internal widgets ──────────────────────────────────────────────────────────

class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border),
        ),
        child: child,
      );
}

enum _StepState { completed, current, upcoming }

class _TimelineStep {
  final String label;
  final String sublabel;
  final String? time;
  final _StepState state;
  const _TimelineStep(
      {required this.label,
      required this.sublabel,
      this.time,
      required this.state});
}

class _TimelineRow extends StatelessWidget {
  final _TimelineStep step;
  final bool showLine;
  const _TimelineRow({super.key, required this.step, required this.showLine});

  @override
  Widget build(BuildContext context) {
    final isCompleted = step.state == _StepState.completed;
    final isCurrent = step.state == _StepState.current;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isCompleted
                    ? AppColors.success
                    : isCurrent
                        ? AppColors.orange
                        : AppColors.surface,
                border: isCurrent
                    ? null
                    : isCompleted
                        ? null
                        : Border.all(color: AppColors.border, width: 2),
                boxShadow: isCurrent
                    ? [
                        BoxShadow(
                          color: AppColors.orange.withValues(alpha: 0.25),
                          blurRadius: 8,
                          spreadRadius: 2,
                        )
                      ]
                    : null,
              ),
              child: Icon(
                isCompleted
                    ? Icons.check_rounded
                    : isCurrent
                        ? Icons.radio_button_checked
                        : Icons.circle_outlined,
                size: isCompleted ? 16 : 14,
                color: isCompleted || isCurrent
                    ? Colors.white
                    : AppColors.textPlaceholder,
              ),
            ),
            if (showLine)
              Container(
                width: 2,
                height: 36,
                margin: const EdgeInsets.symmetric(vertical: 2),
                color: isCompleted ? AppColors.success : AppColors.border,
              ),
          ],
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(bottom: showLine ? 0 : 0, top: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      step.label,
                      style: GoogleFonts.outfit(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: isCurrent
                            ? AppColors.orange
                            : isCompleted
                                ? AppColors.textPrimary
                                : AppColors.textHint,
                      ),
                    ),
                    if (step.time != null) ...[
                      const SizedBox(width: 8),
                      Text(
                        step.time!,
                        style: GoogleFonts.dmSans(
                            fontSize: 11, color: AppColors.textHint),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  step.sublabel,
                  style: GoogleFonts.dmSans(
                    fontSize: 12,
                    color: step.state == _StepState.upcoming
                        ? AppColors.textPlaceholder
                        : AppColors.textMuted,
                  ),
                ),
                if (showLine) const SizedBox(height: 12),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ── Route stop (dot + label / name / phone / address) ─────────────────────────

class _RouteStop extends StatelessWidget {
  final Color dotColor;
  final String label;
  final OrderLocation location;

  const _RouteStop({
    required this.dotColor,
    required this.label,
    required this.location,
  });

  @override
  Widget build(BuildContext context) {
    final name = location.contactName;
    final phone = location.contactPhone;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Container(
            width: 12,
            height: 12,
            decoration:
                BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: GoogleFonts.outfit(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textHint,
                      letterSpacing: 0.8)),
              const SizedBox(height: 2),
              if (name != null && name.isNotEmpty) ...[
                Text(name,
                    style: GoogleFonts.outfit(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary)),
                const SizedBox(height: 1),
              ],
              if (phone != null && phone.isNotEmpty) ...[
                Text('+233 $phone',
                    style: GoogleFonts.dmSans(
                        fontSize: 12, color: AppColors.textMuted)),
                const SizedBox(height: 1),
              ],
              Text(
                location.address,
                style: GoogleFonts.dmSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
