import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/constants/app_constants.dart';

class QuickActionGrid extends StatelessWidget {
  const QuickActionGrid({super.key});

  @override
  Widget build(BuildContext context) {
    final actions = [
      _Action(
          icon: Icons.send_outlined,
          label: 'Send\nPackage',
          color: AppColors.primary,
          route: AppRoutes.newOrder),
      _Action(
          icon: Icons.history_outlined,
          label: 'Past\nOrders',
          color: AppColors.accent,
          route: AppRoutes.pastOrders),
      _Action(
          icon: Icons.location_on_outlined,
          label: 'Track\nOrder',
          color: AppColors.success,
          route: AppRoutes.pastOrders),
      _Action(
          icon: Icons.person_outline,
          label: 'My\nProfile',
          color: const Color(0xFFFFB347),
          route: AppRoutes.profile),
    ];

    return GridView.count(
      crossAxisCount: 4,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      childAspectRatio: 0.85,
      children: actions.map((a) => _ActionTile(action: a)).toList(),
    );
  }
}

class _Action {
  final IconData icon;
  final String label;
  final Color color;
  final String route;
  const _Action(
      {required this.icon,
      required this.label,
      required this.color,
      required this.route});
}

class _ActionTile extends StatelessWidget {
  final _Action action;
  const _ActionTile({required this.action});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push(action.route),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: action.color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(action.icon, color: action.color, size: 26),
          ),
          const SizedBox(height: 8),
          Text(
            action.label,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.3,
                ),
          ),
        ],
      ),
    );
  }
}
