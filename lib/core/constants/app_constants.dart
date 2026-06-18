class AppConstants {
  static const appName = 'Pounds Logistics';

  // Vercel backend base URL — set after the first deploy, e.g.
  // 'https://pounds-backend.vercel.app'. Used by OrderService for the
  // /api/quote and /api/orders endpoints.
  static const backendBaseUrl = 'https://REPLACE-WITH-YOUR-PROJECT.vercel.app';

  // Firestore collections
  static const usersCollection = 'users';
  static const ordersCollection = 'orders';
  static const driversCollection = 'drivers';
  static const trackingCollection = 'tracking';

  // Realtime DB paths
  static const driverLocationPath = 'driver_locations';
  static const orderTrackingPath = 'order_tracking';

  // Order statuses
  static const orderPending = 'pending';
  static const orderAccepted = 'accepted';
  static const orderPickedUp = 'picked_up';
  static const orderInTransit = 'in_transit';
  static const orderDelivered = 'delivered';
  static const orderCancelled = 'cancelled';

  // SharedPreferences keys
  static const prefOnboardingDone = 'onboarding_done';
  static const prefThemeMode = 'theme_mode';
}

class AppRoutes {
  static const splash = '/';
  static const onboarding = '/onboarding';
  static const login = '/login';
  static const register = '/register';
  static const phoneAuth = '/phone-auth';
  static const home = '/home';
  static const deliveries = '/deliveries';
  static const track = '/track';
  static const newOrder = '/order/new';
  static const orderDetail = '/order/:id';
  static const pastOrders = '/deliveries';
  static const liveTracking = '/order/:id/track';
  static const profile = '/profile';
  static const editProfile = '/profile/edit';
}
