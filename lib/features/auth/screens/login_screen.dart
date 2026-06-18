import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/pounds_logo.dart';
import '../providers/auth_provider.dart';
import '../widgets/auth_provider_buttons.dart';

/// Firebase auth is email/password under the hood; the app's visible
/// identifier is the Ghana phone number. This maps one to the other.
String emailFromPhone(String rawPhone) {
  final digits = rawPhone.replaceAll(RegExp(r'\D'), '');
  final local = digits.startsWith('233') ? digits.substring(3) : digits;
  return '233$local@pounds.app';
}

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _phoneCtr = TextEditingController();
  final _emailCtr = TextEditingController();
  final _pwCtr = TextEditingController();
  bool _showPw = false;
  bool _loading = false;
  bool _useEmail = false;
  String _error = '';

  @override
  void dispose() {
    _phoneCtr.dispose();
    _emailCtr.dispose();
    _pwCtr.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    final identifier =
        _useEmail ? _emailCtr.text.trim() : _phoneCtr.text.trim();
    if (identifier.isEmpty || _pwCtr.text.isEmpty) {
      setState(() => _error = 'Please fill in all fields.');
      return;
    }
    setState(() {
      _error = '';
      _loading = true;
    });
    try {
      final email = _useEmail ? identifier : emailFromPhone(identifier);
      await ref
          .read(authNotifierProvider.notifier)
          .signInWithEmail(email, _pwCtr.text);
      if (mounted) context.go(AppRoutes.home);
    } catch (e) {
      if (mounted) {
        setState(() => _error = _useEmail
            ? 'Invalid email or password.'
            : 'Invalid phone number or password.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(24, top + 24, 24, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Back button ─────────────────────────────────
                  GestureDetector(
                    onTap: () =>
                        context.canPop() ? context.pop() : null,
                    child: Transform.translate(
                      offset: const Offset(-8, 0),
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: const Icon(Icons.arrow_back,
                            size: 20, color: AppColors.textSecondary),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ── Branding ────────────────────────────────────
                  const PoundsLogo(size: 44, withWordmark: true),
                  const SizedBox(height: 16),
                  Text(
                    'Welcome back',
                    style: GoogleFonts.outfit(
                      fontSize: 30,
                      fontWeight: FontWeight.w700,
                      color: AppColors.navy,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Sign in to your account',
                    style: GoogleFonts.dmSans(
                        fontSize: 14, color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 24),

                  // ── Phone / Email toggle ────────────────────────
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AppColors.muted,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        _ToggleChip(
                          label: 'Phone',
                          active: !_useEmail,
                          onTap: () => setState(() => _useEmail = false),
                        ),
                        _ToggleChip(
                          label: 'Email',
                          active: _useEmail,
                          onTap: () => setState(() => _useEmail = true),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ── Identifier field ────────────────────────────
                  _FieldLabel(_useEmail ? 'Email Address' : 'Phone Number'),
                  const SizedBox(height: 6),
                  if (_useEmail)
                    AppTextField(
                      controller: _emailCtr,
                      hint: 'you@example.com',
                      icon: Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                    )
                  else
                    AppTextField(
                      controller: _phoneCtr,
                      hint: '24 000 0000',
                      prefix: const PhonePrefix(),
                      keyboardType: TextInputType.phone,
                      inputFormatters: const [GhanaPhoneFormatter()],
                    ),

                  const SizedBox(height: 16),

                  // ── Password field ──────────────────────────────
                  _FieldLabel('Password'),
                  const SizedBox(height: 6),
                  AppTextField(
                    controller: _pwCtr,
                    hint: 'Enter password',
                    icon: Icons.lock_outline_rounded,
                    obscureText: !_showPw,
                    onSubmitted: (_) => _signIn(),
                    suffix: GestureDetector(
                      onTap: () => setState(() => _showPw = !_showPw),
                      child: Icon(
                        _showPw
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        size: 16,
                        color: AppColors.textHint,
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // ── Forgot password ─────────────────────────────
                  Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      'Forgot password?',
                      style: GoogleFonts.dmSans(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.orange,
                      ),
                    ),
                  ),

                  // ── Error ───────────────────────────────────────
                  if (_error.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: AppColors.errorLight,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.errorBorder),
                      ),
                      child: Text(
                        _error,
                        style: GoogleFonts.dmSans(
                            fontSize: 13, color: AppColors.errorText),
                      ),
                    ),
                  ],

                  const SizedBox(height: 16),

                  // ── Sign in button ──────────────────────────────
                  _NavyButton(
                    label: _loading ? 'Signing in…' : 'Sign In',
                    loading: _loading,
                    onTap: _signIn,
                  ),

                  const SizedBox(height: 24),

                  // ── Social auth ─────────────────────────────────
                  const AuthProviderButtons(),
                ],
              ),
            ),
          ),

          // ── Sign up — pinned to bottom ────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 40),
            child: Center(
              child: RichText(
                text: TextSpan(
                  text: "Don't have an account? ",
                  style: GoogleFonts.dmSans(
                      fontSize: 14, color: AppColors.textMuted),
                  children: [
                    WidgetSpan(
                      alignment: PlaceholderAlignment.baseline,
                      baseline: TextBaseline.alphabetic,
                      child: GestureDetector(
                        onTap: () => context.go(AppRoutes.register),
                        child: Text(
                          'Sign Up',
                          style: GoogleFonts.dmSans(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.orange,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Shared widgets ────────────────────────────────────────────────────────────

class _ToggleChip extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;
  const _ToggleChip(
      {required this.label, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) => Expanded(
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: active ? AppColors.surface : Colors.transparent,
              borderRadius: BorderRadius.circular(9),
              boxShadow: active
                  ? [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        blurRadius: 4,
                        offset: const Offset(0, 1),
                      ),
                    ]
                  : null,
            ),
            child: Center(
              child: Text(
                label,
                style: GoogleFonts.dmSans(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color:
                      active ? AppColors.navy : AppColors.textHint,
                ),
              ),
            ),
          ),
        ),
      );
}

class _FieldLabel extends StatelessWidget {
  final String text;
  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) => Text(text, style: AppText.fieldLabel);
}

class _NavyButton extends StatelessWidget {
  final String label;
  final bool loading;
  final VoidCallback onTap;

  const _NavyButton(
      {required this.label, required this.loading, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: loading ? null : onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 18),
          decoration: BoxDecoration(
            color: loading
                ? AppColors.navy.withValues(alpha: 0.6)
                : AppColors.navy,
            borderRadius: BorderRadius.circular(AppRadius.button),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Center(child: Text(label, style: AppText.button)),
        ),
      );
}

