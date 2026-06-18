import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';

/// Normalises raw Firestore status strings into the 5 canonical display statuses.
String normaliseStatus(String raw) {
  switch (raw.toLowerCase()) {
    case 'accepted':
    case 'assigned':
      return 'assigned';
    case 'picked_up':
    case 'in_transit':
    case 'in-transit':
      return 'in_transit';
    default:
      return raw.toLowerCase();
  }
}

bool isActiveStatus(String raw) {
  final s = normaliseStatus(raw);
  return !['delivered', 'cancelled'].contains(s);
}

class _StatusConfig {
  final String label;
  final Color bg;
  final Color text;
  final Color dot;

  const _StatusConfig({
    required this.label,
    required this.bg,
    required this.text,
    required this.dot,
  });
}

const _configs = <String, _StatusConfig>{
  'pending': _StatusConfig(
    label: 'Pending',
    bg: AppColors.statusPendingBg,
    text: AppColors.statusPendingText,
    dot: AppColors.statusPendingDot,
  ),
  'assigned': _StatusConfig(
    label: 'Assigned',
    bg: AppColors.statusAssignedBg,
    text: AppColors.statusAssignedText,
    dot: AppColors.statusAssignedDot,
  ),
  'in_transit': _StatusConfig(
    label: 'In Transit',
    bg: AppColors.statusTransitBg,
    text: AppColors.statusTransitText,
    dot: AppColors.statusTransitDot,
  ),
  'delivered': _StatusConfig(
    label: 'Delivered',
    bg: AppColors.statusDeliveredBg,
    text: AppColors.statusDeliveredText,
    dot: AppColors.statusDeliveredDot,
  ),
  'cancelled': _StatusConfig(
    label: 'Cancelled',
    bg: AppColors.statusCancelledBg,
    text: AppColors.statusCancelledText,
    dot: AppColors.statusCancelledDot,
  ),
};

class StatusBadge extends StatelessWidget {
  final String status;
  final bool small;

  const StatusBadge({super.key, required this.status, this.small = false});

  @override
  Widget build(BuildContext context) {
    final cfg = _configs[normaliseStatus(status)] ??
        const _StatusConfig(
          label: 'Unknown',
          bg: Color(0xFFF3F4F6),
          text: Color(0xFF4B5563),
          dot: Color(0xFF9CA3AF),
        );

    final dotSize = small ? 6.0 : 7.0;
    final fontSize = small ? 11.0 : 13.0;
    final hPad = small ? 10.0 : 12.0;
    final vPad = small ? 4.0 : 6.0;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: hPad, vertical: vPad),
      decoration: BoxDecoration(
        color: cfg.bg,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: dotSize,
            height: dotSize,
            decoration: BoxDecoration(color: cfg.dot, shape: BoxShape.circle),
          ),
          SizedBox(width: small ? 5 : 6),
          Text(
            cfg.label,
            style: GoogleFonts.dmSans(
              fontSize: fontSize,
              fontWeight: FontWeight.w600,
              color: cfg.text,
            ),
          ),
        ],
      ),
    );
  }
}
