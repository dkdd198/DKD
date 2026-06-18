import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/pounds_logo.dart';

const _slides = [
  _Slide(
    emoji: '📦',
    decorEmojis: ['🏍', '📍', '🗺️'],
    title: 'Request a Delivery',
    desc:
        'Enter pickup and dropoff locations. We\'ll match you with a nearby rider instantly.',
    bg: Color(0xFFFEF2E6),
    accent: AppColors.orange,
  ),
  _Slide(
    emoji: '💳',
    decorEmojis: ['💰', '🔒', '✅'],
    title: 'Pay Securely',
    desc:
        'Get an upfront price estimate. Pay easily with Mobile Money or card — no surprises.',
    bg: Color(0xFFDBEAFE),
    accent: Color(0xFF3B82F6),
  ),
  _Slide(
    emoji: '📡',
    decorEmojis: ['📍', '🛵', '🔔'],
    title: 'Track Live',
    desc:
        'Follow your rider in real time on the map. Get notified the moment it\'s delivered.',
    bg: Color(0xFFD1FAE5),
    accent: Color(0xFF10B981),
  ),
];

class _Slide {
  final String emoji;
  final List<String> decorEmojis;
  final String title;
  final String desc;
  final Color bg;
  final Color accent;

  const _Slide({
    required this.emoji,
    required this.decorEmojis,
    required this.title,
    required this.desc,
    required this.bg,
    required this.accent,
  });
}

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with SingleTickerProviderStateMixin {
  int _current = 0;
  late AnimationController _bgCtrl;
  late Animation<Color?> _bgAnim;

  @override
  void initState() {
    super.initState();
    _bgCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 400));
    _bgAnim = ColorTween(
      begin: _slides[0].bg,
      end: _slides[0].bg,
    ).animate(_bgCtrl);
  }

  @override
  void dispose() {
    _bgCtrl.dispose();
    super.dispose();
  }

  void _goTo(int idx) {
    final prev = _slides[_current].bg;
    final next = _slides[idx].bg;
    setState(() => _current = idx);
    _bgAnim = ColorTween(begin: prev, end: next).animate(_bgCtrl);
    _bgCtrl.forward(from: 0);
  }

  void _next() {
    if (_current < _slides.length - 1) {
      _goTo(_current + 1);
    } else {
      context.go(AppRoutes.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    final slide = _slides[_current];
    final top = MediaQuery.of(context).padding.top;

    return AnimatedBuilder(
      animation: _bgAnim,
      builder: (ctx, _) => Scaffold(
        backgroundColor: _bgAnim.value ?? slide.bg,
        body: SafeArea(
          child: Column(
            children: [
              // ── Top bar ────────────────────────────────────────────
              Padding(
                padding: EdgeInsets.fromLTRB(24, top > 0 ? 0 : 16, 24, 0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const PoundsLogo(size: 32),
                    GestureDetector(
                      onTap: () => context.go(AppRoutes.login),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        child: Text(
                          'Skip',
                          style: GoogleFonts.dmSans(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // ── Illustration ───────────────────────────────────────
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Emoji card with decorative corners
                        SizedBox(
                          width: 176,
                          height: 176,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Container(
                                width: 176,
                                height: 176,
                                decoration: BoxDecoration(
                                  color: slide.accent.withValues(alpha: 0.13),
                                  borderRadius: BorderRadius.circular(40),
                                  border: Border.all(
                                    color:
                                        slide.accent.withValues(alpha: 0.15),
                                    width: 2,
                                  ),
                                ),
                              ),
                              Text(slide.emoji,
                                  style: const TextStyle(fontSize: 80)),
                              // Decor emojis
                              Positioned(
                                top: -8,
                                right: -8,
                                child: Text(slide.decorEmojis[0],
                                    style: const TextStyle(fontSize: 24)),
                              ),
                              Positioned(
                                left: -10,
                                top: 72,
                                child: Text(slide.decorEmojis[1],
                                    style: const TextStyle(fontSize: 24)),
                              ),
                              Positioned(
                                bottom: -8,
                                right: -8,
                                child: Text(slide.decorEmojis[2],
                                    style: const TextStyle(fontSize: 24)),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 40),

                        Text(
                          slide.title,
                          style: GoogleFonts.outfit(
                            fontSize: 28,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                            height: 1.2,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          slide.desc,
                          style: GoogleFonts.dmSans(
                            fontSize: 15,
                            color: AppColors.textMuted,
                            height: 1.55,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // ── Dots + CTA ─────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 40),
                child: Column(
                  children: [
                    // Dots
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(_slides.length, (i) {
                        final isActive = i == _current;
                        return GestureDetector(
                          onTap: () => _goTo(i),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            width: isActive ? 24 : 8,
                            height: 8,
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            decoration: BoxDecoration(
                              color: isActive
                                  ? slide.accent
                                  : const Color(0xFFD1D5DB),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        );
                      }),
                    ),

                    const SizedBox(height: 24),

                    // CTA button
                    GestureDetector(
                      onTap: _next,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        decoration: BoxDecoration(
                          color: slide.accent,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: slide.accent.withValues(alpha: 0.35),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              _current < _slides.length - 1
                                  ? 'Next'
                                  : 'Get Started',
                              style: GoogleFonts.outfit(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Icon(Icons.arrow_forward_ios_rounded,
                                size: 14, color: Colors.white),
                          ],
                        ),
                      ),
                    ),

                    // "Already have account" on last slide
                    if (_current == _slides.length - 1) ...[
                      const SizedBox(height: 16),
                      GestureDetector(
                        onTap: () => context.go(AppRoutes.login),
                        child: RichText(
                          text: TextSpan(
                            text: 'Already have an account? ',
                            style: GoogleFonts.dmSans(
                                fontSize: 14, color: AppColors.textMuted),
                            children: [
                              TextSpan(
                                text: 'Log In',
                                style: GoogleFonts.dmSans(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: slide.accent,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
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
