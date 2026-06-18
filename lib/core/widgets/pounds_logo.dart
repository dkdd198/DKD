import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';

/// Pounds Logistics brand lockup, mirroring the Figma PoundsLogo component:
/// square icon mark + two-line text wordmark ("Pounds" navy / "Logistics"
/// orange) rendered as real text, never baked into the image.
class PoundsLogo extends StatelessWidget {
  /// px size of the square icon container.
  final double size;

  /// Show the "Pounds / Logistics" wordmark next to the mark.
  final bool withWordmark;

  /// Light variant — white "Pounds" text for dark/navy backgrounds.
  final bool light;

  const PoundsLogo({
    super.key,
    this.size = 40,
    this.withWordmark = true,
    this.light = false,
  });

  @override
  Widget build(BuildContext context) {
    final icon = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(size * 0.27),
      ),
      clipBehavior: Clip.antiAlias,
      child: Image.asset(
        'assets/images/pounds_logo_icon.png',
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => Center(
          child: Text(
            'P',
            style: GoogleFonts.outfit(
              fontSize: size * 0.5,
              fontWeight: FontWeight.w800,
              color: AppColors.navy,
            ),
          ),
        ),
      ),
    );

    if (!withWordmark) return icon;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        icon,
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Pounds',
              style: GoogleFonts.outfit(
                fontSize: size * 0.45,
                fontWeight: FontWeight.w700,
                color: light ? Colors.white : AppColors.navy,
                height: 1.1,
              ),
            ),
            Text(
              'Logistics',
              style: GoogleFonts.outfit(
                fontSize: size * 0.38,
                fontWeight: FontWeight.w700,
                color: AppColors.orange,
                height: 1.1,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Splash / dark-background variant.
class PoundsLogoLight extends StatelessWidget {
  final double size;
  const PoundsLogoLight({super.key, this.size = 120});

  @override
  Widget build(BuildContext context) =>
      PoundsLogo(size: size, withWordmark: true, light: true);
}
