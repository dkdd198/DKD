import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';

/// The single text-input component for the entire app.
///
/// ⚠️ All text inputs in the app MUST use AppTextField.
/// Do not apply additional decoration, clipping, border radius, or overlays
/// externally — this widget exclusively owns the border radius, border
/// colors, focus state, error state, prefix/suffix slots, and background.
/// The only sanctioned exception is a multiline textarea (Figma uses
/// rounded-xl for those), which lives inline where needed.
///
/// Renders the Figma capsule style: white fill, 2px border (grey → orange on
/// focus, red on error), fully rounded ends. The radius is computed as
/// height/2 — a true stadium shape that never produces the flattened-corner
/// artifact caused by radii larger than the container.
///
/// Every form field (Login, Register, Contact & Location, Package Details,
/// Payment, Profile modals…) must use this widget so shape, border, icon
/// placement, and focus behaviour stay identical app-wide.
class AppTextField extends StatefulWidget {
  final TextEditingController? controller;
  final String? initialValue;
  final String hint;

  /// Leading icon inside the capsule.
  final IconData? icon;

  /// Custom leading widget (e.g. "+233" country chip). Rendered after [icon].
  final Widget? prefix;

  /// Custom trailing widget (e.g. password visibility toggle).
  final Widget? suffix;

  final bool obscureText;
  final TextInputType keyboardType;
  final TextAlign textAlign;
  final bool autocorrect;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final List<TextInputFormatter>? inputFormatters;

  /// Inline error message shown under the field; also turns the border red.
  final String? error;

  final double height;

  const AppTextField({
    super.key,
    this.controller,
    this.initialValue,
    required this.hint,
    this.icon,
    this.prefix,
    this.suffix,
    this.obscureText = false,
    this.keyboardType = TextInputType.text,
    this.textAlign = TextAlign.start,
    this.autocorrect = false,
    this.onChanged,
    this.onSubmitted,
    this.inputFormatters,
    this.error,
    this.height = 58,
  });

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final hasError = widget.error != null;
    final borderColor = hasError
        ? AppColors.error
        : _focused
            ? AppColors.orange
            : AppColors.border;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Focus(
          onFocusChange: (f) => setState(() => _focused = f),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            height: widget.height,
            decoration: BoxDecoration(
              color: AppColors.surface,
              // True capsule — radius never exceeds half the height.
              borderRadius: BorderRadius.circular(widget.height / 2),
              border: Border.all(color: borderColor, width: 2),
              boxShadow: _focused
                  ? [
                      BoxShadow(
                        color: AppColors.orange.withValues(alpha: 0.1),
                        blurRadius: 0,
                        spreadRadius: 4,
                      ),
                    ]
                  : null,
            ),
            child: Row(
              // Icons, prefix, text, and suffix all share one visual center.
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (widget.icon != null)
                  Padding(
                    padding: const EdgeInsets.only(left: 16),
                    child: Icon(widget.icon,
                        size: 16, color: AppColors.textHint),
                  ),
                if (widget.prefix != null) ...[
                  SizedBox(width: widget.icon != null ? 8 : 16),
                  widget.prefix!,
                ],
                Expanded(
                  child: TextFormField(
                    controller: widget.controller,
                    initialValue:
                        widget.controller == null ? widget.initialValue : null,
                    obscureText: widget.obscureText,
                    keyboardType: widget.keyboardType,
                    textAlign: widget.textAlign,
                    // Centers entered text, placeholder, and cursor on the
                    // same vertical axis as the icons/prefix beside them.
                    textAlignVertical: TextAlignVertical.center,
                    autocorrect: widget.autocorrect,
                    style: GoogleFonts.dmSans(
                        fontSize: 14, color: AppColors.textPrimary),
                    decoration: InputDecoration(
                      hintText: widget.hint,
                      hintStyle: GoogleFonts.dmSans(
                          fontSize: 14, color: AppColors.textPlaceholder),
                      // The app theme sets filled:true with a white fill —
                      // inside this capsule that paints a white RECTANGLE
                      // over the rounded border. The outer container owns
                      // the background; the inner field must be transparent.
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      errorBorder: InputBorder.none,
                      // Dense + zero vertical padding: the Row (centered
                      // cross-axis) owns vertical placement, so text and
                      // placeholder share one baseline at every height.
                      isDense: true,
                      contentPadding: EdgeInsets.only(
                        left: (widget.icon == null && widget.prefix == null)
                            ? 18
                            : 10,
                        right: 12,
                      ),
                    ),
                    inputFormatters: widget.inputFormatters,
                    onChanged: widget.onChanged,
                    onFieldSubmitted: widget.onSubmitted,
                  ),
                ),
                if (widget.suffix != null)
                  Padding(
                    padding: const EdgeInsets.only(right: 16),
                    child: widget.suffix!,
                  ),
              ],
            ),
          ),
        ),
        if (hasError)
          Padding(
            padding: const EdgeInsets.only(top: 4, left: 16),
            child: Text(widget.error!,
                style:
                    GoogleFonts.dmSans(fontSize: 12, color: AppColors.error)),
          ),
      ],
    );
  }
}

/// Ghana country-code section used as [AppTextField.prefix] for phone inputs:
/// 🇬🇭 flag → "+233" → dropdown chevron → thin divider. Fixed content, so the
/// phone number starts at the same x-position on every screen.
class PhonePrefix extends StatelessWidget {
  const PhonePrefix({super.key});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.only(right: 10),
        decoration: const BoxDecoration(
          border:
              Border(right: BorderSide(color: AppColors.border, width: 1)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('🇬🇭', style: TextStyle(fontSize: 16)),
            const SizedBox(width: 6),
            Text('+233',
                style: GoogleFonts.dmSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary)),
            const Icon(Icons.keyboard_arrow_down_rounded,
                size: 16, color: AppColors.textHint),
          ],
        ),
      );
}

/// Formats Ghana phone numbers as the user types: strips a leading "233" or
/// "0", caps at 9 significant digits, and groups them "55 636 5768"
/// (00 000 0000). Pasting `233556365768` or `0556365768` both display the
/// same way (the +233 lives in [PhonePrefix]), never duplicating the code.
class GhanaPhoneFormatter extends TextInputFormatter {
  const GhanaPhoneFormatter();

  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    var digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (digits.startsWith('233')) digits = digits.substring(3);
    if (digits.startsWith('0')) digits = digits.substring(1);
    if (digits.length > 9) digits = digits.substring(0, 9);

    final buf = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i == 2 || i == 5) buf.write(' ');
      buf.write(digits[i]);
    }
    final text = buf.toString();
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
