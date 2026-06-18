import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_theme.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// Pounds Logistics design tokens — single source of truth for sizing.
///
/// All values are BASE values: the app applies a global 1.1× text scaler
/// (see app.dart), so a token of 30 renders at ~33px on device. Component
/// dimensions (heights, paddings, radii) are NOT scaled — they are final.
///
/// Usage:
///   Text('Title', style: AppText.pageTitle)
///   SizedBox(height: AppSpace.lg)
///   borderRadius: BorderRadius.circular(AppRadius.button)
///   height: AppSize.inputHeight
/// ─────────────────────────────────────────────────────────────────────────────

// ── Spacing scale ─────────────────────────────────────────────────────────────

abstract final class AppSpace {
  /// 4 — hairline gaps (title → subtitle)
  static const double xxs = 4;

  /// 6 — label → input
  static const double xs = 6;

  /// 8 — icon → text inside rows
  static const double sm = 8;

  /// 12 — between related items (card rows, social buttons)
  static const double md = 12;

  /// 16 — between form fields / stacked cards
  static const double lg = 16;

  /// 24 — between page sections
  static const double xl = 24;

  /// 32 — large section breaks
  static const double xxl = 32;

  /// Horizontal screen padding (all screens)
  static const double screenX = 24;

  /// Card internal padding
  static const double card = 18;

  /// Card internal padding — spacious variant (price summaries, modals)
  static const double cardLg = 22;
}

// ── Corner radii ──────────────────────────────────────────────────────────────

abstract final class AppRadius {
  /// 100 — text inputs are pill-shaped capsules app-wide (Figma)
  static const double input = 100;

  /// 12 — small chips, error boxes
  static const double chip = 12;

  /// 16 — cards, list tiles
  static const double card = 16;

  /// 18 — social/secondary buttons
  static const double secondary = 18;

  /// 20 — primary CTA buttons
  static const double button = 20;

  /// 100 — pills (status badges)
  static const double pill = 100;
}

// ── Component sizes ───────────────────────────────────────────────────────────

abstract final class AppSize {
  /// Text input height
  static const double inputHeight = 58;

  /// Primary button vertical padding (≈64px total with 17pt label)
  static const double buttonPadV = 18;

  /// Social provider button vertical padding (≈88px total)
  static const double socialPadV = 16;

  /// Bottom nav bar height
  static const double navBarHeight = 70;

  /// Bottom nav icon
  static const double navIcon = 26;

  /// Standard inline icon (inside inputs, rows)
  static const double iconSm = 16;

  /// List/menu icon
  static const double iconMd = 22;

  /// Feature icon (social buttons, empty states)
  static const double iconLg = 28;

  /// Standard border width for inputs/cards
  static const double borderW = 2;
}

// ── Typography ────────────────────────────────────────────────────────────────
//
// Headings = Outfit, body = DM Sans (matches the Figma type system).
// Base sizes — rendered ~1.2× larger by the global text scaler.

abstract final class AppText {
  // Headings (Outfit)

  /// Page titles — "Welcome back", "My Deliveries" (renders ≈33px)
  static TextStyle get pageTitle => GoogleFonts.outfit(
      fontSize: 30, fontWeight: FontWeight.w700, color: AppColors.navy, height: 1.2);

  /// Section titles — "Account", "Preferences" (renders ≈15px)
  static TextStyle get sectionTitle => GoogleFonts.outfit(
      fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.textPrimary);

  /// Card titles — "Standard", "Mobile Money" (renders ≈19px)
  static TextStyle get cardTitle => GoogleFonts.outfit(
      fontSize: 17, fontWeight: FontWeight.w600, color: AppColors.textPrimary);

  /// Field labels — "Phone Number", "Password"
  static TextStyle get fieldLabel => GoogleFonts.outfit(
      fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.navy);

  /// Primary button label (renders ≈19px)
  static TextStyle get button => GoogleFonts.outfit(
      fontSize: 17, fontWeight: FontWeight.w600, color: Colors.white);

  /// Uppercase kicker labels — "SELECT A PICKUP DAY"
  static TextStyle get kicker => GoogleFonts.outfit(
      fontSize: 11,
      fontWeight: FontWeight.w700,
      color: AppColors.textHint,
      letterSpacing: 1.2);

  // Body (DM Sans)

  /// Standard body / input text (renders ≈15px)
  static TextStyle get body => GoogleFonts.dmSans(
      fontSize: 14, color: AppColors.textPrimary);

  /// Secondary text — subtitles, descriptions (renders ≈15px)
  static TextStyle get secondary => GoogleFonts.dmSans(
      fontSize: 13.5, color: AppColors.textMuted);

  /// Placeholder text inside inputs
  static TextStyle get placeholder => GoogleFonts.dmSans(
      fontSize: 14, color: AppColors.textPlaceholder);

  /// Small captions / timestamps
  static TextStyle get caption => GoogleFonts.dmSans(
      fontSize: 12, color: AppColors.textHint);

  /// Emphasized inline link — "Sign Up", "Forgot password?"
  static TextStyle get link => GoogleFonts.dmSans(
      fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.orange);

  /// Bottom nav label
  static TextStyle get navLabel =>
      GoogleFonts.dmSans(fontSize: 12, fontWeight: FontWeight.w500);
}
