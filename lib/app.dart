import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/constants/app_constants.dart';
import 'core/util/global_keys.dart';
import 'features/auth/providers/auth_provider.dart';
import 'services/messaging_service.dart';

/// iOS-style rubber-band overscroll on every scrollable
/// (matches the Figma BouncyScroll behaviour).
class _BouncyScrollBehavior extends ScrollBehavior {
  const _BouncyScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics());
}

class DeliveryApp extends ConsumerWidget {
  const DeliveryApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);

    // Register this device for push notifications once the user is signed in.
    ref.listen<AsyncValue<User?>>(authStateProvider, (prev, next) {
      final user = next.value;
      if (user != null) {
        MessagingService.instance.registerForUser(user.uid);
      }
    });

    return MaterialApp.router(
      title: AppConstants.appName,
      scaffoldMessengerKey: scaffoldMessengerKey,
      theme: AppTheme.light,
      themeMode: ThemeMode.light,
      routerConfig: router,
      scrollBehavior: const _BouncyScrollBehavior(),
      debugShowCheckedModeBanner: false,
      // Global 1.1× type scale for large (6.7"+) devices — keeps every
      // hierarchy relationship intact while improving readability.
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: const TextScaler.linear(1.1),
        ),
        child: child!,
      ),
    );
  }
}
