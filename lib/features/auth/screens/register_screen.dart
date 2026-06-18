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
import 'login_screen.dart' show emailFromPhone;

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _nameCtr = TextEditingController();
  final _phoneCtr = TextEditingController();
  final _emailCtr = TextEditingController();
  final _pwCtr = TextEditingController();
  bool _showPw = false;
  bool _agreed = false;
  bool _loading = false;
  Map<String, String> _errors = {};

  @override
  void dispose() {
    _nameCtr.dispose();
    _phoneCtr.dispose();
    _emailCtr.dispose();
    _pwCtr.dispose();
    super.dispose();
  }

  Map<String, String> _validate() {
    final e = <String, String>{};
    if (_nameCtr.text.trim().isEmpty) e['name'] = 'Name is required';
    if (_phoneCtr.text.trim().isEmpty) e['phone'] = 'Phone is required';
    if (_pwCtr.text.length < 6) e['password'] = 'Min 6 characters';
    if (!_agreed) e['agreed'] = 'Please accept the terms';
    return e;
  }

  Future<void> _signUp() async {
    final errs = _validate();
    if (errs.isNotEmpty) {
      setState(() => _errors = errs);
      return;
    }
    setState(() {
      _errors = {};
      _loading = true;
    });
    try {
      await ref.read(authNotifierProvider.notifier).registerWithEmail(
            emailFromPhone(_phoneCtr.text),
            _pwCtr.text,
            _nameCtr.text.trim(),
          );
      if (mounted) context.go(AppRoutes.home);
    } catch (e) {
      if (mounted) {
        setState(() => _errors = {'general': e.toString()});
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // Pop back if possible; this screen is usually reached via context.go
  // (no stack), so fall back to the Login screen instead of exiting.
  void _goBack() {
    context.canPop() ? context.pop() : context.go(AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;

    return BackButtonListener(
      onBackButtonPressed: () async {
        _goBack();
        return true;
      },
      child: Scaffold(
      backgroundColor: AppColors.background,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ──────────────────────────────────────────────
            Container(
              color: AppColors.surface,
              padding: EdgeInsets.fromLTRB(24, top + 16, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GestureDetector(
                    onTap: _goBack,
                    child: Transform.translate(
                      offset: const Offset(-8, 0),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: AppColors.muted,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.arrow_back,
                            size: 20, color: AppColors.textSecondary),
                      ),
                    ),
                  ),
                  const PoundsLogo(size: 44),
                  const SizedBox(height: 16),
                  Text(
                    'Create account',
                    style: GoogleFonts.outfit(
                      fontSize: 30,
                      fontWeight: FontWeight.w700,
                      color: AppColors.navy,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Join Pounds Logistics — deliveries made simple.',
                    style: GoogleFonts.dmSans(
                        fontSize: 14, color: AppColors.textHint),
                  ),
                ],
              ),
            ),

            // ── Form ────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Full name
                  _RegFieldLabel('Full Name'),
                  const SizedBox(height: 6),
                  AppTextField(
                    controller: _nameCtr,
                    icon: Icons.person_outline_rounded,
                    hint: 'Abena Mensah',
                    error: _errors['name'],
                  ),

                  const SizedBox(height: 16),

                  // Phone
                  _RegFieldLabel('Phone Number'),
                  const SizedBox(height: 6),
                  AppTextField(
                    controller: _phoneCtr,
                    hint: '24 000 0000',
                    prefix: const PhonePrefix(),
                    keyboardType: TextInputType.phone,
                    inputFormatters: const [GhanaPhoneFormatter()],
                    error: _errors['phone'],
                  ),

                  const SizedBox(height: 16),

                  // Email (optional)
                  _RegFieldLabel('Email (optional)'),
                  const SizedBox(height: 6),
                  AppTextField(
                    controller: _emailCtr,
                    icon: Icons.mail_outline_rounded,
                    hint: 'you@email.com',
                    keyboardType: TextInputType.emailAddress,
                  ),

                  const SizedBox(height: 16),

                  // Password
                  _RegFieldLabel('Password'),
                  const SizedBox(height: 6),
                  AppTextField(
                    controller: _pwCtr,
                    hint: 'At least 6 characters',
                    icon: Icons.lock_outline_rounded,
                    obscureText: !_showPw,
                    error: _errors['password'],
                    suffix: GestureDetector(
                      onTap: () => setState(() => _showPw = !_showPw),
                      child: Icon(
                        _showPw
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        size: 18,
                        color: AppColors.textHint,
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Terms checkbox
                  GestureDetector(
                    onTap: () => setState(() => _agreed = !_agreed),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          width: 20,
                          height: 20,
                          margin: const EdgeInsets.only(top: 2),
                          decoration: BoxDecoration(
                            color: _agreed ? AppColors.navy : AppColors.surface,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: _agreed ? AppColors.navy : AppColors.border,
                              width: 2,
                            ),
                          ),
                          child: _agreed
                              ? const Icon(Icons.check_rounded,
                                  size: 13, color: Colors.white)
                              : null,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: RichText(
                            text: TextSpan(
                              text: "I agree to Pounds Logistics' ",
                              style: GoogleFonts.dmSans(
                                  fontSize: 13, color: AppColors.textMuted),
                              children: [
                                TextSpan(
                                  text: 'Terms of Service',
                                  style: GoogleFonts.dmSans(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.orange,
                                  ),
                                ),
                                TextSpan(
                                  text: ' and ',
                                  style: GoogleFonts.dmSans(
                                      fontSize: 13,
                                      color: AppColors.textMuted),
                                ),
                                TextSpan(
                                  text: 'Privacy Policy',
                                  style: GoogleFonts.dmSans(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.orange,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_errors['agreed'] != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4, left: 30),
                      child: Text(_errors['agreed']!,
                          style: GoogleFonts.dmSans(
                              fontSize: 12, color: AppColors.error)),
                    ),

                  if (_errors['general'] != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.errorLight,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(_errors['general']!,
                          style: GoogleFonts.dmSans(
                              fontSize: 13, color: AppColors.error)),
                    ),
                  ],

                  const SizedBox(height: 24),

                  // Create account button
                  GestureDetector(
                    onTap: _loading ? null : _signUp,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      decoration: BoxDecoration(
                        color: _loading
                            ? AppColors.navy.withValues(alpha: 0.6)
                            : AppColors.navy,
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.navy.withValues(alpha: 0.2),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Center(
                        child: Text(
                          _loading ? 'Creating account…' : 'Create Account',
                          style: GoogleFonts.outfit(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Social sign-up options
                  const AuthProviderButtons(dividerText: 'or sign up with'),

                  const SizedBox(height: 24),

                  // Sign in link
                  Center(
                    child: RichText(
                      text: TextSpan(
                        text: 'Already have an account? ',
                        style: GoogleFonts.dmSans(
                            fontSize: 14, color: AppColors.textMuted),
                        children: [
                          WidgetSpan(
                            child: GestureDetector(
                              onTap: () => context.go(AppRoutes.login),
                              child: Text(
                                'Sign In',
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
                ],
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}

// ── Shared widgets ─────────────────────────────────────────────────────────────

class _RegFieldLabel extends StatelessWidget {
  final String text;
  const _RegFieldLabel(this.text);

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: GoogleFonts.outfit(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppColors.navy,
        ),
      );
}

