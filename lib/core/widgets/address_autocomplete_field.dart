import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/places_service.dart';
import '../theme/app_theme.dart';
import 'app_text_field.dart';

/// Address input with Google Places autocomplete.
///
/// Wraps the shared [AppTextField]; suggestions render in a card directly
/// below the field. Selecting one fills the field with the formatted address
/// and reports the resolved coordinates via [onResolved].
class AddressAutocompleteField extends StatefulWidget {
  final String hint;
  final String? initialValue;
  final String? error;
  final double height;

  /// Fired on every text change (raw text, like a normal field).
  final ValueChanged<String>? onChanged;

  /// Fired when the user picks a suggestion and it resolves to coordinates.
  final ValueChanged<ResolvedPlace>? onResolved;

  const AddressAutocompleteField({
    super.key,
    required this.hint,
    this.initialValue,
    this.error,
    this.height = 48,
    this.onChanged,
    this.onResolved,
  });

  @override
  State<AddressAutocompleteField> createState() =>
      _AddressAutocompleteFieldState();
}

class _AddressAutocompleteFieldState extends State<AddressAutocompleteField> {
  late final TextEditingController _ctr;
  Timer? _debounce;
  List<PlaceSuggestion> _suggestions = [];
  bool _suppressLookup = false;

  @override
  void initState() {
    super.initState();
    _ctr = TextEditingController(text: widget.initialValue ?? '');
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _ctr.dispose();
    super.dispose();
  }

  void _onChanged(String v) {
    widget.onChanged?.call(v);
    if (_suppressLookup) return;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () async {
      final results = await PlacesService.instance.autocomplete(v);
      if (mounted) setState(() => _suggestions = results);
    });
  }

  Future<void> _select(PlaceSuggestion s) async {
    setState(() => _suggestions = []);
    _suppressLookup = true;
    _ctr.text = s.full;
    widget.onChanged?.call(s.full);
    _suppressLookup = false;

    final place = await PlacesService.instance.details(s.placeId);
    if (place != null) {
      if (place.address.isNotEmpty && mounted) {
        _suppressLookup = true;
        _ctr.text = place.address;
        widget.onChanged?.call(place.address);
        _suppressLookup = false;
      }
      widget.onResolved?.call(place);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppTextField(
          controller: _ctr,
          hint: widget.hint,
          icon: Icons.location_on_outlined,
          error: widget.error,
          height: widget.height,
          onChanged: _onChanged,
        ),
        if (_suggestions.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 6),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                for (var i = 0; i < _suggestions.length && i < 4; i++) ...[
                  if (i > 0)
                    const Divider(
                        height: 1, indent: 44, color: AppColors.muted),
                  InkWell(
                    onTap: () => _select(_suggestions[i]),
                    borderRadius: BorderRadius.circular(16),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      child: Row(
                        children: [
                          const Icon(Icons.place_outlined,
                              size: 18, color: AppColors.textHint),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _suggestions[i].primary,
                                  style: GoogleFonts.dmSans(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textPrimary),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                if (_suggestions[i].secondary.isNotEmpty)
                                  Text(
                                    _suggestions[i].secondary,
                                    style: GoogleFonts.dmSans(
                                        fontSize: 12,
                                        color: AppColors.textMuted),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                              ],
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
    );
  }
}
