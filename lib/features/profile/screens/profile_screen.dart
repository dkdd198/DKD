import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import 'package:geolocator/geolocator.dart';
import '../../../core/widgets/address_autocomplete_field.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../services/places_service.dart';
import '../../auth/providers/auth_provider.dart';
import '../../order/providers/order_provider.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  /// When true, opens the Default Location editor immediately
  /// (deep link from the Home screen's "Change" chip).
  final bool openLocationEditor;

  const ProfileScreen({super.key, this.openLocationEditor = false});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _showEditProfile = false;
  bool _showEditLocation = false;

  @override
  void initState() {
    super.initState();
    _showEditLocation = widget.openLocationEditor;
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    final userAsync = ref.watch(currentUserProfileProvider);
    final allOrders = ref.watch(pastOrdersProvider);

    return BackButtonListener(
      // Edit Profile / Default Location are inline overlays, not routes —
      // back must close them first. Registered inside the tab's
      // _DoubleBackScope, so this listener has priority; returning false
      // when no overlay is open defers to the root double-back-to-exit.
      onBackButtonPressed: () async {
        if (_showEditProfile || _showEditLocation) {
          setState(() {
            _showEditProfile = false;
            _showEditLocation = false;
          });
          return true;
        }
        return false;
      },
      child: Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // ── Main scrollable body ─────────────────────────────────
          userAsync.when(
            loading: () =>
                const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('Error: $e')),
            data: (user) {
              if (user == null) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.person_outline,
                          size: 64, color: AppColors.textHint),
                      const SizedBox(height: 16),
                      Text('Not signed in',
                          style: GoogleFonts.outfit(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary)),
                      const SizedBox(height: 16),
                      GestureDetector(
                        onTap: () => context.go(AppRoutes.login),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 24, vertical: 12),
                          decoration: BoxDecoration(
                            color: AppColors.navy,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text('Sign In',
                              style: GoogleFonts.outfit(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white)),
                        ),
                      ),
                    ],
                  ),
                );
              }

              final initials = user.displayName.isNotEmpty
                  ? user.displayName
                      .split(' ')
                      .where((w) => w.isNotEmpty)
                      .take(2)
                      .map((w) => w[0].toUpperCase())
                      .join()
                  : '?';

              final completedCount = allOrders.value
                      ?.where((o) =>
                          o.status == 'delivered')
                      .length ??
                  0;
              final totalCount = allOrders.value?.length ?? 0;

              return SingleChildScrollView(
                child: Column(
                  children: [
                    // Header
                    Container(
                      color: AppColors.surface,
                      padding: EdgeInsets.fromLTRB(
                          20, top + 16, 24, 20),
                      child: Row(
                        children: [
                          Container(
                            width: 64,
                            height: 58,
                            decoration: BoxDecoration(
                              color: AppColors.orange,
                              borderRadius:
                                  BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.orange
                                      .withValues(alpha: 0.3),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Center(
                              child: Text(
                                initials,
                                style: GoogleFonts.outfit(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                Text(
                                  user.displayName,
                                  style: GoogleFonts.outfit(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                    height: 1.2,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  user.phoneNumber ??
                                      user.email ??
                                      '',
                                  style: GoogleFonts.dmSans(
                                      fontSize: 13,
                                      color: AppColors.textHint),
                                ),
                              ],
                            ),
                          ),
                          GestureDetector(
                            onTap: () => setState(
                                () => _showEditProfile = true),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: AppColors.orangeLight,
                                borderRadius:
                                    BorderRadius.circular(10),
                              ),
                              child: Text(
                                'Edit',
                                style: GoogleFonts.dmSans(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.orange,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Stats
                    Padding(
                      padding: const EdgeInsets.all(18),
                      child: Row(
                        children: [
                          _StatCard(
                              label: 'Deliveries',
                              value: '$totalCount',
                              emoji: '📦'),
                          const SizedBox(width: 10),
                          _StatCard(
                              label: 'Completed',
                              value: '$completedCount',
                              emoji: '✅'),
                          const SizedBox(width: 10),
                          const _StatCard(
                              label: 'Saved Spots',
                              value: '3',
                              emoji: '📍'),
                        ],
                      ),
                    ),

                    // Menu sections
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                      child: Column(
                        children: [
                          _MenuSection(
                            title: 'ACCOUNT',
                            items: [
                              _MenuItem(
                                icon: Icons.person_outline_rounded,
                                label: 'Edit Profile',
                                onTap: () => setState(
                                    () => _showEditProfile = true),
                              ),
                              _MenuItem(
                                icon: Icons.location_on_outlined,
                                label: 'Default Location',
                                subtitle: user.defaultLocation ??
                                    'Not set',
                                onTap: () => setState(
                                    () => _showEditLocation = true),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          _MenuSection(
                            title: 'PREFERENCES',
                            items: [
                              _MenuItem(
                                icon: Icons.notifications_outlined,
                                label: 'Notifications',
                                subtitle: 'All notifications on',
                                onTap: () {},
                              ),
                              _MenuItem(
                                icon: Icons.shield_outlined,
                                label: 'Privacy & Security',
                                onTap: () {},
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          _MenuSection(
                            title: 'SUPPORT',
                            items: [
                              _MenuItem(
                                icon: Icons.help_outline_rounded,
                                label: 'Help & FAQs',
                                onTap: () {},
                              ),
                              _MenuItem(
                                icon: Icons.star_outline_rounded,
                                label: 'Rate Pounds Logistics',
                                onTap: () {},
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),

                          // Sign out
                          GestureDetector(
                            onTap: () =>
                                _confirmSignOut(context, ref),
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                  vertical: 14),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius:
                                    BorderRadius.circular(16),
                                border: Border.all(
                                  color: AppColors.error
                                      .withValues(alpha: 0.3),
                                  width: 2,
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.logout,
                                      size: 18,
                                      color: AppColors.error),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Sign Out',
                                    style: GoogleFonts.outfit(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.error,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 80),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),

          // ── Edit Profile modal ────────────────────────────────────
          if (_showEditProfile)
            _EditProfileModal(
              onClose: () =>
                  setState(() => _showEditProfile = false),
            ),

          // ── Edit Location modal ───────────────────────────────────
          if (_showEditLocation)
            _EditLocationModal(
              onClose: () =>
                  setState(() => _showEditLocation = false),
            ),
        ],
      ),
      ),
    );
  }

  Future<void> _confirmSignOut(
      BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Sign out?',
            style: GoogleFonts.outfit(fontWeight: FontWeight.w700)),
        content: const Text(
            'You will need to sign in again to use the app.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(
                foregroundColor: AppColors.error),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await ref.read(authNotifierProvider.notifier).signOut();
      if (context.mounted) context.go(AppRoutes.login);
    }
  }
}

// ── Edit Profile Modal ────────────────────────────────────────────────────────

class _EditProfileModal extends ConsumerStatefulWidget {
  final VoidCallback onClose;
  const _EditProfileModal({required this.onClose});

  @override
  ConsumerState<_EditProfileModal> createState() =>
      _EditProfileModalState();
}

class _EditProfileModalState
    extends ConsumerState<_EditProfileModal> {
  late TextEditingController _nameCtr;
  late TextEditingController _phoneCtr;
  late TextEditingController _emailCtr;
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    final user =
        ref.read(currentUserProfileProvider).value;
    _nameCtr =
        TextEditingController(text: user?.displayName ?? '');
    _phoneCtr =
        TextEditingController(text: user?.phoneNumber ?? '');
    _emailCtr =
        TextEditingController(text: user?.email ?? '');
  }

  @override
  void dispose() {
    _nameCtr.dispose();
    _phoneCtr.dispose();
    _emailCtr.dispose();
    super.dispose();
  }

  void _save() {
    setState(() => _saved = true);
    Future.delayed(
        const Duration(milliseconds: 800), widget.onClose);
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;

    return Positioned.fill(
      child: Container(
        color: AppColors.background,
        child: Column(
          children: [
            Container(
              color: AppColors.surface,
              padding:
                  EdgeInsets.fromLTRB(24, top + 16, 24, 16),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: widget.onClose,
                    child: Transform.translate(
                      offset: const Offset(-8, 0),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        margin: const EdgeInsets.only(right: 4),
                        decoration: BoxDecoration(
                          color: AppColors.muted,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.arrow_back,
                            size: 20,
                            color: AppColors.textSecondary),
                      ),
                    ),
                  ),
                  Text(
                    'Edit Profile',
                    style: GoogleFonts.outfit(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(22),
                child: Column(
                  children: [
                    // Avatar
                    const SizedBox(height: 8),
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: AppColors.orange,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.orange
                                .withValues(alpha: 0.3),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Center(
                        child: Text(
                          _nameCtr.text.isNotEmpty
                              ? _nameCtr.text
                                  .split(' ')
                                  .where((w) => w.isNotEmpty)
                                  .take(2)
                                  .map((w) => w[0].toUpperCase())
                                  .join()
                              : '?',
                          style: GoogleFonts.outfit(
                            fontSize: 30,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    _ModalFieldLabel('Full Name'),
                    const SizedBox(height: 6),
                    AppTextField(
                      controller: _nameCtr,
                      hint: '',
                      icon: Icons.person_outline_rounded,
                    ),
                    const SizedBox(height: 14),
                    _ModalFieldLabel('Phone Number'),
                    const SizedBox(height: 6),
                    AppTextField(
                      controller: _phoneCtr,
                      hint: '24 000 0000',
                      prefix: const PhonePrefix(),
                      keyboardType: TextInputType.phone,
                      inputFormatters: const [GhanaPhoneFormatter()],
                    ),
                    const SizedBox(height: 14),
                    _ModalFieldLabel('Email Address'),
                    const SizedBox(height: 6),
                    AppTextField(
                      controller: _emailCtr,
                      hint: '',
                      icon: Icons.mail_outline_rounded,
                      keyboardType: TextInputType.emailAddress,
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding:
                  const EdgeInsets.fromLTRB(24, 8, 24, 32),
              child: GestureDetector(
                onTap: _save,
                child: Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(vertical: 18),
                  decoration: BoxDecoration(
                    color: AppColors.orange,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.orange
                            .withValues(alpha: 0.3),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_saved)
                          const Icon(Icons.check_rounded,
                              size: 16, color: Colors.white),
                        if (_saved) const SizedBox(width: 6),
                        Text(
                          _saved ? 'Saved!' : 'Save Changes',
                          style: GoogleFonts.outfit(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Edit Location Modal ───────────────────────────────────────────────────────

class _EditLocationModal extends ConsumerStatefulWidget {
  final VoidCallback onClose;
  const _EditLocationModal({required this.onClose});

  @override
  ConsumerState<_EditLocationModal> createState() =>
      _EditLocationModalState();
}

class _EditLocationModalState extends ConsumerState<_EditLocationModal> {
  static const _labels = ['Home', 'Office', 'Airport'];
  static const _icons = {
    'Home': Icons.home_outlined,
    'Office': Icons.business_outlined,
    'Airport': Icons.flight_takeoff_outlined,
  };

  /// Which slot is currently being edited (shows the autocomplete field).
  String? _editing;
  bool _saving = false;

  Future<void> _saveSpot(String label, String address) async {
    final user = ref.read(currentUserProfileProvider).value;
    if (user == null) return;
    setState(() => _saving = true);
    final updated = user.copyWith(
      savedLocations: {...user.savedLocations, label: address},
    );
    await ref.read(authServiceProvider).updateProfile(updated);
    ref.invalidate(currentUserProfileProvider);
    if (mounted) {
      setState(() {
        _editing = null;
        _saving = false;
      });
    }
  }

  Future<void> _setDefault(String address) async {
    final user = ref.read(currentUserProfileProvider).value;
    if (user == null) return;
    setState(() => _saving = true);
    await ref
        .read(authServiceProvider)
        .updateProfile(user.copyWith(defaultLocation: address));
    ref.invalidate(currentUserProfileProvider);
    if (mounted) {
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle_rounded,
                  size: 18, color: Colors.white),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Default location set ✓',
                  style: GoogleFonts.dmSans(
                      fontSize: 14, color: Colors.white),
                ),
              ),
            ],
          ),
          duration: const Duration(seconds: 2),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        ),
      );
      widget.onClose();
    }
  }

  /// GPS → reverse geocode → save to the slot being edited.
  Future<void> _useCurrentLocation(String label) async {
    setState(() => _saving = true);
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw Exception('Location permission denied');
      }
      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      final place = await PlacesService.instance
          .reverseGeocode(pos.latitude, pos.longitude);
      if (place != null && place.address.isNotEmpty) {
        await _saveSpot(label, place.address);
        return;
      }
      throw Exception('Could not resolve address');
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Couldn\'t get your location. Check location permission & GPS.',
              style: GoogleFonts.dmSans(fontSize: 13, color: Colors.white),
            ),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12)),
            margin: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    final user = ref.watch(currentUserProfileProvider).value;

    return Positioned.fill(
      child: Container(
        color: AppColors.background,
        child: Column(
          children: [
            Container(
              color: AppColors.surface,
              padding: EdgeInsets.fromLTRB(24, top + 16, 24, 16),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: widget.onClose,
                    child: Transform.translate(
                      offset: const Offset(-8, 0),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        margin: const EdgeInsets.only(right: 4),
                        decoration: BoxDecoration(
                          color: AppColors.muted,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.arrow_back,
                            size: 20, color: AppColors.textSecondary),
                      ),
                    ),
                  ),
                  Text(
                    'Default Location',
                    style: GoogleFonts.outfit(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (_saving) ...[
                    const Spacer(),
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: AppColors.orange),
                    ),
                  ],
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'MY SAVED SPOTS',
                      style: GoogleFonts.outfit(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textHint,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Tap a spot to make it your default. Use the pencil to set its address.',
                      style: GoogleFonts.dmSans(
                          fontSize: 13, color: AppColors.textMuted),
                    ),
                    const SizedBox(height: 14),
                    for (final label in _labels) ...[
                      _SpotCard(
                        label: label,
                        icon: _icons[label]!,
                        address: user?.savedLocations[label],
                        isDefault: user?.defaultLocation != null &&
                            user!.defaultLocation ==
                                user.savedLocations[label] &&
                            user.savedLocations[label] != null,
                        isEditing: _editing == label,
                        onTap: () {
                          final addr = user?.savedLocations[label];
                          if (addr != null && addr.isNotEmpty) {
                            _setDefault(addr);
                          } else {
                            setState(() => _editing = label);
                          }
                        },
                        onEdit: () => setState(
                            () => _editing = _editing == label ? null : label),
                      ),
                      if (_editing == label) ...[
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: AddressAutocompleteField(
                            hint: 'Search for an address',
                            initialValue: user?.savedLocations[label] ?? '',
                            height: 52,
                            onResolved: (place) =>
                                _saveSpot(label, place.address),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: GestureDetector(
                            onTap: _saving
                                ? null
                                : () => _useCurrentLocation(label),
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                  vertical: 12),
                              decoration: BoxDecoration(
                                color: AppColors.navyLight,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.my_location_rounded,
                                      size: 16, color: AppColors.navy),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Use my current location',
                                    style: GoogleFonts.dmSans(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.navy,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Saved spot card ───────────────────────────────────────────────────────────

class _SpotCard extends StatelessWidget {
  final String label;
  final IconData icon;
  final String? address;
  final bool isDefault;
  final bool isEditing;
  final VoidCallback onTap;
  final VoidCallback onEdit;

  const _SpotCard({
    required this.label,
    required this.icon,
    required this.address,
    required this.isDefault,
    required this.isEditing,
    required this.onTap,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final hasAddress = address != null && address!.isNotEmpty;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: isDefault ? AppColors.orangeLight : AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isDefault || isEditing
                ? AppColors.orange
                : AppColors.border,
            width: isDefault || isEditing ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: isDefault ? AppColors.orange : AppColors.muted,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon,
                  size: 20,
                  color: isDefault ? Colors.white : AppColors.textHint),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: GoogleFonts.outfit(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: isDefault
                          ? AppColors.orange
                          : AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    hasAddress ? address! : 'Not set — tap to add',
                    style: GoogleFonts.dmSans(
                      fontSize: 12,
                      color: hasAddress
                          ? AppColors.textHint
                          : AppColors.textPlaceholder,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (isDefault)
              const Padding(
                padding: EdgeInsets.only(right: 8),
                child: Icon(Icons.check_rounded,
                    size: 18, color: AppColors.orange),
              ),
            GestureDetector(
              onTap: onEdit,
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.muted,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  isEditing ? Icons.close_rounded : Icons.edit_outlined,
                  size: 16,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Modal field label ─────────────────────────────────────────────────────────

class _ModalFieldLabel extends StatelessWidget {
  final String text;
  const _ModalFieldLabel(this.text);

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: GoogleFonts.outfit(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppColors.textSecondary,
        ),
      );
}

// ── Stat card ─────────────────────────────────────────────────────────────────

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final String emoji;

  const _StatCard(
      {required this.label, required this.value, required this.emoji});

  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: [
              Text(emoji, style: const TextStyle(fontSize: 20)),
              const SizedBox(height: 4),
              Text(
                value,
                style: GoogleFonts.outfit(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                label,
                style: GoogleFonts.dmSans(
                    fontSize: 11, color: AppColors.textHint),
              ),
            ],
          ),
        ),
      );
}

// ── Menu section ──────────────────────────────────────────────────────────────

class _MenuSection extends StatelessWidget {
  final String title;
  final List<_MenuItem> items;

  const _MenuSection({required this.title, required this.items});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              title,
              style: GoogleFonts.outfit(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.textHint,
                letterSpacing: 1.2,
              ),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: List.generate(items.length, (i) {
                final item = items[i];
                return Column(
                  children: [
                    GestureDetector(
                      onTap: item.onTap,
                      behavior: HitTestBehavior.opaque,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 14),
                        child: Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: AppColors.muted,
                                borderRadius:
                                    BorderRadius.circular(10),
                              ),
                              child: Icon(item.icon,
                                  size: 18,
                                  color: AppColors.textSecondary),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.label,
                                    style: GoogleFonts.dmSans(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  if (item.subtitle != null)
                                    Text(
                                      item.subtitle!,
                                      style: GoogleFonts.dmSans(
                                          fontSize: 12,
                                          color: AppColors.textHint),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                ],
                              ),
                            ),
                            const Icon(Icons.chevron_right,
                                size: 16,
                                color: AppColors.textPlaceholder),
                          ],
                        ),
                      ),
                    ),
                    if (i < items.length - 1)
                      const Divider(
                          height: 1,
                          indent: 64,
                          color: AppColors.muted),
                  ],
                );
              }),
            ),
          ),
        ],
      );
}

class _MenuItem {
  final IconData icon;
  final String label;
  final String? subtitle;
  final VoidCallback onTap;

  const _MenuItem({
    required this.icon,
    required this.label,
    this.subtitle,
    required this.onTap,
  });
}
