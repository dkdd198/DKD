import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_theme.dart';
import '../../order/providers/order_provider.dart';
import '../../order/models/order_model.dart';

class LiveTrackingScreen extends ConsumerStatefulWidget {
  final String orderId;
  const LiveTrackingScreen({super.key, required this.orderId});

  @override
  ConsumerState<LiveTrackingScreen> createState() => _LiveTrackingScreenState();
}

class _LiveTrackingScreenState extends ConsumerState<LiveTrackingScreen> {
  bool _sheetExpanded = false;
  bool _showCancelConfirm = false;

  @override
  Widget build(BuildContext context) {
    final ordersAsync = ref.watch(activeOrdersProvider);

    return ordersAsync.when(
      data: (orders) {
        final order = orders.isNotEmpty
            ? orders.firstWhere(
                (o) => o.id == widget.orderId,
                orElse: () => orders.first,
              )
            : _emptyOrder();
        return _buildScreen(order);
      },
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(
        body: Center(child: Text('Error: $e')),
      ),
    );
  }

  OrderModel _emptyOrder() => OrderModel(
        id: widget.orderId,
        customerId: '',
        pickup: const OrderLocation(
            address: 'Pickup', coordinates: LatLng(lat: 0, lng: 0)),
        dropoff: const OrderLocation(
            address: 'Dropoff', coordinates: LatLng(lat: 0, lng: 0)),
        status: 'pending',
        estimatedFare: 0,
        createdAt: DateTime.now(),
      );

  Widget _buildScreen(OrderModel order) {
    final canCancel =
        order.status == 'pending' || order.status == 'accepted';
    final screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      backgroundColor: const Color(0xFFE8F0E8),
      body: Stack(
        children: [
          // ── Map ─────────────────────────────────────────────────────────
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            bottom: _sheetExpanded ? screenHeight * 0.78 : screenHeight * 0.4,
            child: _MapView(
              pickup: order.pickup.address,
              dropoff: order.dropoff.address,
            ),
          ),

          // ── Back button ─────────────────────────────────────────────────
          Positioned(
            top: MediaQuery.of(context).padding.top + 12,
            left: 16,
            child: GestureDetector(
              onTap: () => context.pop(),
              child: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Icon(Icons.arrow_back,
                    size: 20, color: AppColors.textSecondary),
              ),
            ),
          ),

          // ── Bottom sheet ────────────────────────────────────────────────
          AnimatedPositioned(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
            left: 0,
            right: 0,
            bottom: 0,
            height: _sheetExpanded ? screenHeight * 0.78 : screenHeight * 0.42,
            child: Container(
              decoration: const BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 24,
                    offset: Offset(0, -4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  GestureDetector(
                    onTap: () =>
                        setState(() => _sheetExpanded = !_sheetExpanded),
                    child: Padding(
                      padding: const EdgeInsets.only(top: 12, bottom: 4),
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.border,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Status + ETA
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _StatusBadge(status: order.status),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: AppColors.orangeLight,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  'ETA 12 min',
                                  style: GoogleFonts.outfit(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.orange,
                                  ),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 16),

                          // Rider card
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.background,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: AppColors.orangeLight,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                        color: AppColors.orange.withOpacity(0.2),
                                        width: 2),
                                  ),
                                  child: const Center(
                                    child: Text('🏍',
                                        style: TextStyle(fontSize: 24)),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Kwame Asante',
                                        style: GoogleFonts.outfit(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                      Row(
                                        children: [
                                          const Icon(Icons.star,
                                              size: 14,
                                              color: Color(0xFFF59E0B)),
                                          const SizedBox(width: 3),
                                          Text(
                                            '4.8  ·  Your rider',
                                            style: GoogleFonts.dmSans(
                                              fontSize: 12,
                                              color: AppColors.textHint,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                Row(
                                  children: [
                                    _ActionBtn(
                                      icon: Icons.phone,
                                      bgColor: AppColors.orange,
                                      onTap: () {},
                                    ),
                                    const SizedBox(width: 8),
                                    _ActionBtn(
                                      icon: Icons.chat_bubble_outline,
                                      bgColor: AppColors.muted,
                                      iconColor: AppColors.textSecondary,
                                      onTap: () {},
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 20),

                          // Timeline
                          Text(
                            'Delivery status',
                            style: GoogleFonts.outfit(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 12),
                          _DeliveryTimeline(status: order.status),

                          const SizedBox(height: 16),

                          // Fare
                          if (order.estimatedFare > 0)
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: AppColors.background,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Delivery fee',
                                    style: GoogleFonts.dmSans(
                                        fontSize: 13,
                                        color: AppColors.textMuted),
                                  ),
                                  Text(
                                    'GH₵ ${order.estimatedFare.toStringAsFixed(2)}',
                                    style: GoogleFonts.outfit(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.orange,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                          const SizedBox(height: 16),

                          // Cancel
                          if (canCancel && !_showCancelConfirm)
                            GestureDetector(
                              onTap: () =>
                                  setState(() => _showCancelConfirm = true),
                              child: Container(
                                width: double.infinity,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                      color: AppColors.error, width: 2),
                                ),
                                child: Center(
                                  child: Text(
                                    'Cancel Delivery',
                                    style: GoogleFonts.outfit(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.error,
                                    ),
                                  ),
                                ),
                              ),
                            ),

                          if (_showCancelConfirm)
                            Container(
                              padding: const EdgeInsets.all(18),
                              decoration: BoxDecoration(
                                color: AppColors.errorLight,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                    color: AppColors.error.withOpacity(0.3)),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Cancel this delivery?',
                                    style: GoogleFonts.outfit(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'This action cannot be undone.',
                                    style: GoogleFonts.dmSans(
                                        fontSize: 13,
                                        color: AppColors.textMuted),
                                  ),
                                  const SizedBox(height: 14),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: GestureDetector(
                                          onTap: () => setState(
                                              () => _showCancelConfirm = false),
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                                vertical: 10),
                                            decoration: BoxDecoration(
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              border: Border.all(
                                                  color: AppColors.border),
                                            ),
                                            child: Center(
                                              child: Text(
                                                'Keep it',
                                                style: GoogleFonts.dmSans(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w600,
                                                  color: AppColors.textSecondary,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: GestureDetector(
                                          onTap: () => context.pop(),
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                                vertical: 10),
                                            decoration: BoxDecoration(
                                              color: AppColors.error,
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            child: Center(
                                              child: Text(
                                                'Yes, cancel',
                                                style: GoogleFonts.dmSans(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w600,
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ),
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

// ── Map View ──────────────────────────────────────────────────────────────────

class _MapView extends StatefulWidget {
  final String pickup;
  final String dropoff;
  const _MapView({required this.pickup, required this.dropoff});

  @override
  State<_MapView> createState() => _MapViewState();
}

class _MapViewState extends State<_MapView> {
  double _riderX = 42;
  double _riderY = 55;

  @override
  void initState() {
    super.initState();
    _tick();
  }

  void _tick() {
    Future.delayed(const Duration(seconds: 2), () {
      if (!mounted) return;
      setState(() {
        _riderX = (_riderX + (_riderX > 60 ? -3.0 : 3.0)).clamp(20.0, 70.0);
        _riderY = (_riderY + (_riderY > 65 ? -2.0 : 2.0)).clamp(30.0, 70.0);
      });
      _tick();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        CustomPaint(
          painter: _MapPainter(riderX: _riderX, riderY: _riderY),
          size: Size.infinite,
        ),
        Positioned(
          top: MediaQuery.of(context).padding.top + 64,
          left: 16,
          right: 16,
          child: Row(
            children: [
              Expanded(
                child: _Chip(
                    color: AppColors.success,
                    label: widget.pickup.split(',').first),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _Chip(
                    color: AppColors.orange,
                    label: widget.dropoff.split(',').first),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  final Color color;
  final String label;
  const _Chip({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.9),
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 6),
        ],
      ),
      child: Row(
        children: [
          Container(
              width: 8,
              height: 8,
              decoration:
                  BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.dmSans(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MapPainter extends CustomPainter {
  final double riderX;
  final double riderY;
  _MapPainter({required this.riderX, required this.riderY});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height),
        Paint()..color = const Color(0xFFE8EFE2));

    final road = Paint()..color = Colors.white.withOpacity(0.9);
    for (final y in [0.15, 0.35, 0.55, 0.75, 0.9]) {
      canvas.drawRect(
          Rect.fromLTWH(0, size.height * y, size.width, size.height * 0.035),
          road);
    }
    for (final x in [0.2, 0.45, 0.7, 0.9]) {
      canvas.drawRect(
          Rect.fromLTWH(size.width * x, 0, size.width * 0.03, size.height),
          road);
    }

    final blockColors = [
      const Color(0xFFD4E0CC),
      const Color(0xFFC8D8C0),
      const Color(0xFFCCDAC4),
    ];
    final blocks = [
      [0.03, 0.02, 0.14, 0.11],
      [0.22, 0.02, 0.18, 0.11],
      [0.48, 0.02, 0.17, 0.11],
      [0.73, 0.02, 0.14, 0.11],
      [0.03, 0.18, 0.14, 0.14],
      [0.22, 0.18, 0.18, 0.14],
      [0.48, 0.18, 0.17, 0.14],
      [0.73, 0.18, 0.14, 0.14],
    ];
    for (var i = 0; i < blocks.length; i++) {
      final b = blocks[i];
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(size.width * b[0], size.height * b[1],
              size.width * b[2], size.height * b[3]),
          const Radius.circular(4),
        ),
        Paint()..color = blockColors[i % 3],
      );
    }

    final rx = size.width * riderX / 100;
    final ry = size.height * riderY / 100;
    final px = size.width * 0.5;
    final py = size.height * 0.52;
    final dx = size.width * 0.72;
    final dy = size.height * 0.76;

    // Dashed route
    final routePaint = Paint()
      ..color = AppColors.orange.withOpacity(0.6)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final path = Path()
      ..moveTo(rx, ry)
      ..lineTo(px, py)
      ..lineTo(dx, dy);
    _dashed(canvas, path, routePaint, 8, 5);

    // Pins
    _pin(canvas, px, py, AppColors.success);
    _pin(canvas, dx, dy, AppColors.orange);

    // Rider
    canvas.drawCircle(
        Offset(rx, ry), 16, Paint()..color = const Color(0xFF1E3A8A));
    canvas.drawCircle(
        Offset(rx, ry),
        16,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5);
  }

  void _pin(Canvas canvas, double x, double y, Color color) {
    final p = Paint()..color = color;
    canvas.drawCircle(Offset(x, y - 14), 9, p);
    canvas.drawCircle(Offset(x, y - 14), 3.5, Paint()..color = Colors.white);
    canvas.drawPath(
        Path()
          ..moveTo(x - 5, y - 7)
          ..lineTo(x + 5, y - 7)
          ..lineTo(x, y + 2),
        p);
  }

  void _dashed(
      Canvas canvas, Path path, Paint paint, double on, double off) {
    for (final m in path.computeMetrics()) {
      double d = 0;
      while (d < m.length) {
        final end = (d + on).clamp(0.0, m.length);
        canvas.drawPath(m.extractPath(d, end), paint);
        d += on + off;
      }
    }
  }

  @override
  bool shouldRepaint(_MapPainter o) =>
      o.riderX != riderX || o.riderY != riderY;
}

// ── Timeline ──────────────────────────────────────────────────────────────────

class _DeliveryTimeline extends StatelessWidget {
  final String status;
  const _DeliveryTimeline({required this.status});

  static const _steps = [
    ('Order Placed', 'Delivery confirmed'),
    ('Rider Assigned', 'Rider heading to pickup'),
    ('Picked Up', 'Package collected'),
    ('In Transit', 'On the way to you'),
    ('Delivered', 'Package delivered'),
  ];

  int get _current {
    switch (status) {
      case 'pending':
        return 0;
      case 'accepted':
        return 1;
      case 'picked_up':
        return 2;
      case 'in_transit':
        return 3;
      case 'delivered':
        return 4;
      default:
        return 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final cur = _current;
    return Column(
      children: List.generate(_steps.length, (i) {
        final (label, sub) = _steps[i];
        final done = i < cur;
        final active = i == cur;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 26,
              child: Column(
                children: [
                  Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: done
                          ? AppColors.success
                          : active
                              ? AppColors.orange
                              : AppColors.surface,
                      shape: BoxShape.circle,
                      border: done || active
                          ? null
                          : Border.all(color: AppColors.border, width: 2),
                      boxShadow: active
                          ? [
                              BoxShadow(
                                color: AppColors.orange.withOpacity(0.25),
                                blurRadius: 8,
                                spreadRadius: 2,
                              )
                            ]
                          : null,
                    ),
                    child: done
                        ? const Icon(Icons.check, size: 12, color: Colors.white)
                        : active
                            ? Center(
                                child: Container(
                                  width: 7,
                                  height: 7,
                                  decoration: const BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              )
                            : Center(
                                child: Container(
                                  width: 5,
                                  height: 5,
                                  decoration: const BoxDecoration(
                                    color: AppColors.border,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                  ),
                  if (i < _steps.length - 1)
                    Container(
                      width: 1.5,
                      height: 26,
                      margin: const EdgeInsets.symmetric(vertical: 1),
                      color: done ? AppColors.success : AppColors.border,
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                    bottom: i < _steps.length - 1 ? 14 : 0, top: 2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: GoogleFonts.outfit(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: active
                            ? AppColors.orange
                            : done
                                ? AppColors.textPrimary
                                : AppColors.textHint,
                      ),
                    ),
                    Text(
                      sub,
                      style: GoogleFonts.dmSans(
                        fontSize: 11,
                        color: done || active
                            ? AppColors.textMuted
                            : AppColors.textPlaceholder,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      }),
    );
  }
}

// ── Status badge (shared) ─────────────────────────────────────────────────────

class _StatusBadge extends StatelessWidget {
  final String status;
  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color text;
    Color dot;
    switch (status) {
      case 'pending':
        bg = AppColors.statusPendingBg;
        text = AppColors.statusPendingText;
        dot = AppColors.warning;
        break;
      case 'accepted':
        bg = AppColors.statusAssignedBg;
        text = AppColors.statusAssignedText;
        dot = const Color(0xFF3B82F6);
        break;
      case 'in_transit':
      case 'picked_up':
        bg = AppColors.statusTransitBg;
        text = AppColors.statusTransitText;
        dot = const Color(0xFF7C3AED);
        break;
      case 'delivered':
        bg = AppColors.statusDeliveredBg;
        text = AppColors.statusDeliveredText;
        dot = AppColors.success;
        break;
      default:
        bg = AppColors.statusCancelledBg;
        text = AppColors.statusCancelledText;
        dot = AppColors.textHint;
    }
    final label = status
        .replaceAll('_', ' ')
        .split(' ')
        .map((w) => w.isNotEmpty ? w[0].toUpperCase() + w.substring(1) : w)
        .join(' ');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
          color: bg, borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: dot, shape: BoxShape.circle)),
          const SizedBox(width: 5),
          Text(label,
              style: GoogleFonts.dmSans(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: text)),
        ],
      ),
    );
  }
}

class _ActionBtn extends StatelessWidget {
  final IconData icon;
  final Color bgColor;
  final Color? iconColor;
  final VoidCallback onTap;
  const _ActionBtn(
      {required this.icon,
      required this.bgColor,
      this.iconColor,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
            color: bgColor, borderRadius: BorderRadius.circular(12)),
        child: Icon(icon, size: 18, color: iconColor ?? Colors.white),
      ),
    );
  }
}
