import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../features/auth/providers/auth_provider.dart';
import '../../features/auth/screens/login_screen.dart';
import '../../features/auth/screens/register_screen.dart';
import '../../features/auth/screens/phone_auth_screen.dart';
import '../../features/home/screens/home_screen.dart';
import '../../features/order/screens/new_order_screen.dart';
import '../../features/order/screens/past_orders_screen.dart';
import '../../features/order/screens/delivery_detail_screen.dart';
import '../../features/order/screens/order_success_screen.dart';
import '../../features/tracking/screens/live_tracking_screen.dart';
import '../../features/profile/screens/profile_screen.dart';
import '../../features/profile/screens/edit_profile_screen.dart';
import '../../features/splash/screens/splash_screen.dart';
import '../../features/onboarding/screens/onboarding_screen.dart';
import '../constants/app_constants.dart';
import '../theme/app_theme.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authStateProvider);

  return GoRouter(
    initialLocation: AppRoutes.splash,
    redirect: (context, state) {
      final isAuthenticated = authState.value != null;
      final loc = state.matchedLocation;

      const authRoutes = [
        AppRoutes.splash,
        AppRoutes.login,
        AppRoutes.register,
        AppRoutes.phoneAuth,
        AppRoutes.onboarding,
      ];

      if (!isAuthenticated && !authRoutes.contains(loc)) return AppRoutes.login;
      if (isAuthenticated &&
          (loc == AppRoutes.login ||
              loc == AppRoutes.register ||
              loc == AppRoutes.onboarding)) {
        return AppRoutes.home;
      }
      return null;
    },
    routes: [
      // ── Pre-auth ────────────────────────────────────────────────────────
      GoRoute(path: AppRoutes.splash, builder: (_, __) => const SplashScreen()),
      GoRoute(path: AppRoutes.onboarding, builder: (_, __) => const OnboardingScreen()),
      GoRoute(path: AppRoutes.login, builder: (_, __) => const LoginScreen()),
      GoRoute(path: AppRoutes.register, builder: (_, __) => const RegisterScreen()),
      GoRoute(path: AppRoutes.phoneAuth, builder: (_, __) => const PhoneAuthScreen()),

      // ── Main shell — 3 tabs: Home / Deliveries / Profile ────────────────
      ShellRoute(
        builder: (context, state, child) =>
            _AppShell(location: state.matchedLocation, child: child),
        routes: [
          GoRoute(
            path: AppRoutes.home,
            builder: (_, __) => const _DoubleBackScope(child: HomeScreen()),
          ),
          GoRoute(
            path: AppRoutes.deliveries,
            builder: (_, __) => const _DoubleBackScope(child: PastOrdersScreen()),
          ),
          GoRoute(
            path: AppRoutes.profile,
            builder: (_, state) => _DoubleBackScope(
              child: ProfileScreen(
                // /profile?edit=location opens the Default Location
                // editor directly (Home screen "Change" link).
                openLocationEditor:
                    state.uri.queryParameters['edit'] == 'location',
              ),
            ),
          ),
        ],
      ),

      // ── Full-screen flows ────────────────────────────────────────────────
      GoRoute(path: AppRoutes.newOrder, builder: (_, __) => const NewOrderScreen()),
      GoRoute(
        path: '/order/:id/success',
        builder: (_, state) =>
            OrderSuccessScreen(orderId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/order/:id',
        builder: (_, state) =>
            DeliveryDetailScreen(orderId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/order/:id/track',
        builder: (_, state) =>
            LiveTrackingScreen(orderId: state.pathParameters['id']!),
      ),
      GoRoute(path: AppRoutes.editProfile, builder: (_, __) => const EditProfileScreen()),
    ],
  );
});

// ── Shell with 3-tab bottom nav ───────────────────────────────────────────────

class _AppShell extends StatefulWidget {
  final String location;
  final Widget child;
  const _AppShell({required this.location, required this.child});

  @override
  State<_AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<_AppShell> {
  static const _tabs = [
    AppRoutes.home,
    AppRoutes.deliveries,
    AppRoutes.profile,
  ];

  @override
  Widget build(BuildContext context) {
    final currentIndex = _tabs.indexOf(widget.location).clamp(0, _tabs.length - 1);

    return Scaffold(
        body: widget.child,
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: const Border(top: BorderSide(color: AppColors.border, width: 1)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 12,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          child: SafeArea(
            top: false,
            child: SizedBox(
              height: 70,
              child: Row(
                children: [
                  _NavItem(
                    icon: Icons.home_outlined,
                    activeIcon: Icons.home_rounded,
                    label: 'Home',
                    isActive: currentIndex == 0,
                    onTap: () => context.go(_tabs[0]),
                  ),
                  _NavItem(
                    icon: Icons.inventory_2_outlined,
                    activeIcon: Icons.inventory_2,
                    svgIcon: _lucidePackageSvg,
                    label: 'Deliveries',
                    isActive: currentIndex == 1,
                    onTap: () => context.go(_tabs[1]),
                  ),
                  _NavItem(
                    icon: Icons.person_outline_rounded,
                    activeIcon: Icons.person_rounded,
                    label: 'Profile',
                    isActive: currentIndex == 2,
                    onTap: () => context.go(_tabs[2]),
                  ),
                ],
              ),
            ),
          ),
        ),
    );
  }
}

// ── Double-back-to-exit scope (placed on each tab route) ─────────────────────
//
// BackButtonListener placed INSIDE each tab route's widget tree gets the
// highest priority — it fires before go_router's RouterDelegate can handle
// the back press. Returning true consumes the event completely.

class _DoubleBackScope extends StatefulWidget {
  final Widget child;
  const _DoubleBackScope({super.key, required this.child});

  @override
  State<_DoubleBackScope> createState() => _DoubleBackScopeState();
}

class _DoubleBackScopeState extends State<_DoubleBackScope> {
  // Static so the 2-second window persists across tab switches
  static DateTime? _lastBackPress;

  Future<bool> _handleBack() async {
    final now = DateTime.now();
    final isSecond = _lastBackPress != null &&
        now.difference(_lastBackPress!) <= const Duration(seconds: 2);
    if (isSecond) {
      _lastBackPress = null;
      await SystemNavigator.pop();
      return true;
    } else {
      _lastBackPress = now;
      if (mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Press back again to exit',
              style: GoogleFonts.dmSans(fontSize: 14, color: Colors.white),
            ),
            duration: const Duration(seconds: 2),
            backgroundColor: AppColors.navy,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12)),
            margin: const EdgeInsets.fromLTRB(24, 0, 24, 16),
          ),
        );
      }
      return true;
    }
  }

  @override
  Widget build(BuildContext context) {
    return BackButtonListener(
      onBackButtonPressed: _handleBack,
      child: widget.child,
    );
  }
}

// ── Nav item ──────────────────────────────────────────────────────────────────

// Lucide "package" glyph — exact match for the Figma bottom nav icon.
const _lucidePackageSvg = '''
<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M11 21.73a2 2 0 0 0 2 0l7-4A2 2 0 0 0 21 16V8a2 2 0 0 0-1-1.73l-7-4a2 2 0 0 0-2 0l-7 4A2 2 0 0 0 3 8v8a2 2 0 0 0 1 1.73z"/><path d="M12 22V12"/><path d="m3.3 7 7.703 4.734a2 2 0 0 0 1.994 0L20.7 7"/><path d="m7.5 4.27 9 5.15"/></svg>
''';

class _NavItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  /// When set, renders this SVG (lucide glyph) instead of the material icons.
  final String? svgIcon;

  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.isActive,
    required this.onTap,
    this.svgIcon,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOutCubic,
            decoration: BoxDecoration(
              // Navy pill behind the active tab (Figma: #1A2F6E at ~7%)
              color: isActive
                  ? AppColors.navy.withValues(alpha: 0.07)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (svgIcon != null)
                  SvgPicture.string(
                    // Figma bumps the stroke to 2.5 on the active tab.
                    isActive
                        ? svgIcon!.replaceFirst(
                            'stroke-width="2"', 'stroke-width="2.5"')
                        : svgIcon!,
                    width: 26,
                    height: 26,
                    colorFilter: ColorFilter.mode(
                      isActive ? AppColors.navy : AppColors.textHint,
                      BlendMode.srcIn,
                    ),
                  )
                else
                  Icon(
                    isActive ? activeIcon : icon,
                    size: 26,
                    color: isActive ? AppColors.navy : AppColors.textHint,
                  ),
                const SizedBox(height: 3),
                Text(
                  label,
                  style: GoogleFonts.dmSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: isActive ? AppColors.navy : AppColors.textHint,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
