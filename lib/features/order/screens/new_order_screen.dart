import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/address_autocomplete_field.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../services/order_service.dart';
import '../models/order_model.dart';
import '../providers/order_provider.dart';

// ─── Data model ───────────────────────────────────────────────────────────────

typedef _Role = String; // 'sending' | 'receiving'

class _ContactInfo {
  String name;
  String phone;
  String address;

  /// Resolved coordinates from Places autocomplete (null until selected).
  double? lat;
  double? lng;

  _ContactInfo({this.name = '', this.phone = '', this.address = ''});
}

class _Item {
  String id;
  String name;
  String quantity;
  String weight;
  _Item({required this.id, this.name = '', this.quantity = '', this.weight = ''});
}

class _Draft {
  _Role role = 'sending';
  _ContactInfo sender = _ContactInfo();
  _ContactInfo recipient = _ContactInfo();
  String packageSize = 'medium';
  String deliveryType = 'standard';
  String pickupDay = 'today'; // today | tomorrow | custom
  String customDate = '';
  String reference = '';
  String instructions = '';
  String packageValue = '';
  List<_Item> items = [_Item(id: '1')];
  String payMethod = 'momo'; // momo | card
}

// ─── Step types ───────────────────────────────────────────────────────────────

enum _Step { role, location, details, options, estimate, payment }

// ─── Pricing config ───────────────────────────────────────────────────────────

const _sizes = {
  'small':  (icon: '📦',  label: 'Small',  desc: 'Envelope, phone, docs',        price: 18),
  'medium': (icon: '🗃️', label: 'Medium', desc: 'Shoes, small appliance',        price: 28),
  'large':  (icon: '📫',  label: 'Large',  desc: 'Bags, large boxes',             price: 42),
};

const _deliveryTypes = {
  'standard': (icon: '⚡',  label: 'Standard', desc: 'Same-day — before 10 AM',       eta: 'Same day',        price: 0),
  'express':  (icon: '🚀',  label: 'Express',  desc: 'Within 2 hours after pickup',    eta: 'Within 2 hours', price: 10),
  'postal':   (icon: '📮',  label: 'Postal',   desc: '2–3 days after pickup',          eta: '2–3 days',       price: -6),
};

const _savedLocations = [
  (label: 'Home',    full: '2 Nyaniba Estates, East Legon, Accra', short: 'East Legon'),
  (label: 'Office',  full: 'Ring Road Central, Accra',             short: 'Ring Road'),
  (label: 'Airport', full: 'Kotoka International Airport, Accra',  short: 'Airport'),
];

const _weightOptions = ['< 1 kg', '1 – 5 kg', '5 – 10 kg', '10 – 20 kg', '20 kg+'];

// ─── Main screen ──────────────────────────────────────────────────────────────

class NewOrderScreen extends ConsumerStatefulWidget {
  const NewOrderScreen({super.key});

  @override
  ConsumerState<NewOrderScreen> createState() => _NewOrderScreenState();
}

class _NewOrderScreenState extends ConsumerState<NewOrderScreen> {
  _Step _step = _Step.role;
  final _draft = _Draft();

  static const _stepTitles = {
    _Step.role:     'Request a Delivery',
    _Step.location: 'Contact & Location',
    _Step.details:  'Package Details',
    _Step.options:  'Delivery Options',
    _Step.estimate: 'Price Estimate',
    _Step.payment:  'Payment',
  };

  void _next() {
    final steps = _Step.values;
    final idx = steps.indexOf(_step);
    if (idx >= steps.length - 1) return;
    setState(() => _step = steps[idx + 1]);
    if (_step == _Step.estimate) _fetchQuote();
  }

  void _prev() {
    final steps = _Step.values;
    final idx = steps.indexOf(_step);
    if (idx == 0) {
      context.canPop() ? context.pop() : context.go('/home');
    } else {
      setState(() => _step = steps[idx - 1]);
    }
  }

  int get _price {
    final base = _sizes[_draft.packageSize]?.price ?? 28;
    final extra = _deliveryTypes[_draft.deliveryType]?.price ?? 0;
    return base + extra;
  }

  /// Server quote fetched when entering the estimate step. The local _price
  /// (size base + type modifier, no distance) is the placeholder until — or
  /// in case — the quote arrives.
  FareQuote? _quote;
  bool _quoting = false;

  double get _displayPrice => _quote?.fare ?? _price.toDouble();

  // Resolved via Places autocomplete; Accra center as fallback for
  // free-typed addresses.
  LatLng get _pickupCoords => LatLng(
      lat: _draft.sender.lat ?? 5.6037, lng: _draft.sender.lng ?? -0.1870);
  LatLng get _dropoffCoords => LatLng(
      lat: _draft.recipient.lat ?? 5.5500, lng: _draft.recipient.lng ?? -0.2167);

  Future<void> _fetchQuote() async {
    setState(() {
      _quote = null;
      _quoting = true;
    });
    try {
      final quote = await ref.read(orderServiceProvider).quoteFare(
            pickup: _pickupCoords,
            dropoff: _dropoffCoords,
            packageSize: _draft.packageSize,
            deliveryType: _draft.deliveryType,
          );
      if (mounted) {
        setState(() {
          _quote = quote;
          _quoting = false;
        });
      }
    } catch (_) {
      // Quote is a preview; createOrder still prices server-side on confirm.
      if (mounted) setState(() => _quoting = false);
    }
  }

  Future<void> _confirm() async {
    final notifier = ref.read(newOrderProvider.notifier);
    final order = await notifier.placeOrder(
      pickup: OrderLocation(
        address: _draft.sender.address,
        coordinates: _pickupCoords,
        contactName: _draft.sender.name,
        contactPhone: _draft.sender.phone,
      ),
      dropoff: OrderLocation(
        address: _draft.recipient.address,
        coordinates: _dropoffCoords,
        contactName: _draft.recipient.name,
        contactPhone: _draft.recipient.phone,
      ),
      packageSize: _draft.packageSize,
      deliveryType: _draft.deliveryType,
      packageDescription: '${_sizes[_draft.packageSize]?.label ?? ''} package',
      notes: _draft.instructions.isNotEmpty ? _draft.instructions : null,
    );
    if (mounted) {
      if (order != null) {
        context.go('/order/${order.id}/success');
      } else {
        context.go('/home');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    final steps = _Step.values;
    final stepIdx = steps.indexOf(_step);

    return BackButtonListener(
      // Native back steps backwards through the wizard; only the first
      // step actually leaves the screen (handled inside _prev).
      onBackButtonPressed: () async {
        _prev();
        return true;
      },
      child: Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          // ── Header ──────────────────────────────────────────────
          Container(
            color: AppColors.surface,
            padding: EdgeInsets.fromLTRB(24, top + 16, 24, 14),
            child: Column(
              children: [
                Row(
                  children: [
                    GestureDetector(
                      onTap: _prev,
                      child: Transform.translate(
                        offset: const Offset(-8, 0),
                        child: const Padding(
                          padding: EdgeInsets.all(8),
                          child: Icon(Icons.arrow_back,
                              size: 22, color: AppColors.textPrimary),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _stepTitles[_step] ?? '',
                        style: GoogleFonts.outfit(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    // Step dots
                    Row(
                      children: List.generate(steps.length, (i) {
                        final isActive = i == stepIdx;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          width: isActive ? 20 : 6,
                          height: 6,
                          margin: const EdgeInsets.only(left: 3),
                          decoration: BoxDecoration(
                            color: i <= stepIdx
                                ? AppColors.orange
                                : const Color(0xFFD1D5DB),
                            borderRadius: BorderRadius.circular(3),
                          ),
                        );
                      }),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                // Progress bar
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: (stepIdx + 1) / steps.length,
                    backgroundColor: AppColors.muted,
                    valueColor: const AlwaysStoppedAnimation(AppColors.orange),
                    minHeight: 4,
                  ),
                ),
              ],
            ),
          ),

          // ── Step content ────────────────────────────────────────
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              // Default layoutBuilder centers short content vertically —
              // pin steps to the top so content starts under the header.
              layoutBuilder: (current, previous) => Stack(
                alignment: Alignment.topCenter,
                children: [
                  ...previous,
                  if (current != null) current,
                ],
              ),
              child: KeyedSubtree(
                key: ValueKey(_step),
                child: switch (_step) {
                  _Step.role     => _RoleStep(draft: _draft, onNext: _next, rebuild: () => setState(() {})),
                  _Step.location => _LocationStep(draft: _draft, onNext: _next, rebuild: () => setState(() {})),
                  _Step.details  => _DetailsStep(draft: _draft, onNext: _next, rebuild: () => setState(() {})),
                  _Step.options  => _OptionsStep(draft: _draft, onNext: _next, price: _price, rebuild: () => setState(() {})),
                  _Step.estimate => _EstimateStep(
                      draft: _draft,
                      price: _displayPrice,
                      distanceKm: _quote?.distanceKm,
                      quoting: _quoting,
                      onNext: _next),
                  _Step.payment  => _PaymentStep(price: _displayPrice, onConfirm: _confirm),
                },
              ),
            ),
          ),
        ],
      ),
      ),
    );
  }
}

// ─── Step 1: Role ─────────────────────────────────────────────────────────────

class _RoleStep extends StatelessWidget {
  final _Draft draft;
  final VoidCallback onNext;
  final VoidCallback rebuild;
  const _RoleStep({required this.draft, required this.onNext, required this.rebuild});

  @override
  Widget build(BuildContext context) {
    return _StepShell(
      cta: _OrangeBtn(label: 'Continue', onTap: onNext),
      children: [
        Text('What are you doing?',
            style: GoogleFonts.outfit(
                fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
        const SizedBox(height: 4),
        Text('Tell us which side of this delivery you\'re on.',
            style: GoogleFonts.dmSans(fontSize: 13, color: AppColors.textHint)),
        const SizedBox(height: 20),
        for (final r in [
          (value: 'sending', icon: Icons.arrow_upward_rounded, title: "I'm sending a package",
            desc: "You are the sender. Enter your pickup details and the recipient's info.",
            color: AppColors.orange, bg: AppColors.orangeLight),
          (value: 'receiving', icon: Icons.arrow_downward_rounded, title: "I'm receiving a package",
            desc: "Someone is sending to you. Enter the sender's details and your delivery address.",
            color: const Color(0xFF3B82F6), bg: const Color(0xFFDBEAFE)),
        ]) ...[
          _RoleCard(
            r: r,
            selected: draft.role == r.value,
            onTap: () { draft.role = r.value; rebuild(); },
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class _RoleCard extends StatelessWidget {
  final ({String value, IconData icon, String title, String desc, Color color, Color bg}) r;
  final bool selected;
  final VoidCallback onTap;
  const _RoleCard({required this.r, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: selected ? r.bg : AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
                color: selected ? r.color : AppColors.border, width: 2),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: selected ? r.color : AppColors.muted,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(r.icon,
                    size: 24,
                    color: selected ? Colors.white : AppColors.textHint),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(r.title,
                        style: GoogleFonts.outfit(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color:
                                selected ? r.color : AppColors.textPrimary)),
                    const SizedBox(height: 2),
                    Text(r.desc,
                        style: GoogleFonts.dmSans(
                            fontSize: 12,
                            color: selected
                                ? r.color.withValues(alpha: 0.75)
                                : AppColors.textMuted)),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? r.color : Colors.transparent,
                  border: Border.all(
                      color: selected ? r.color : AppColors.border, width: 2),
                ),
                child: selected
                    ? const Icon(Icons.circle, size: 8, color: Colors.white)
                    : null,
              ),
            ],
          ),
        ),
      );
}

// ─── Step 2: Location ─────────────────────────────────────────────────────────

class _LocationStep extends StatefulWidget {
  final _Draft draft;
  final VoidCallback onNext;
  final VoidCallback rebuild;
  const _LocationStep({required this.draft, required this.onNext, required this.rebuild});

  @override
  State<_LocationStep> createState() => _LocationStepState();
}

class _LocationStepState extends State<_LocationStep> {
  Map<String, String> _errors = {};

  Map<String, String> _validate() {
    final e = <String, String>{};
    if (widget.draft.sender.name.isEmpty) e['s.name'] = 'Required';
    if (widget.draft.sender.phone.isEmpty) e['s.phone'] = 'Required';
    if (widget.draft.sender.address.isEmpty) e['s.address'] = 'Required';
    if (widget.draft.recipient.name.isEmpty) e['r.name'] = 'Required';
    if (widget.draft.recipient.phone.isEmpty) e['r.phone'] = 'Required';
    if (widget.draft.recipient.address.isEmpty) e['r.address'] = 'Required';
    return e;
  }

  @override
  Widget build(BuildContext context) {
    final isSending = widget.draft.role == 'sending';

    return _StepShell(
      cta: _OrangeBtn(
        label: 'Continue',
        onTap: () {
          final e = _validate();
          if (e.isNotEmpty) {
            setState(() => _errors = e);
          } else {
            widget.onNext();
          }
        },
      ),
      children: [
          // Helper text
          Text(
            isSending
                ? "Enter your info and the recipient's contact & address."
                : "Enter the sender's info and your contact & address.",
            style: GoogleFonts.dmSans(
                fontSize: 14, color: AppColors.textMuted),
          ),
          const SizedBox(height: 20),

          // Sender
          _ContactSection(
            dot: AppColors.success,
            title: isSending ? 'YOUR PICKUP DETAILS' : "SENDER'S DETAILS",
            info: widget.draft.sender,
            prefix: isSending ? 'Your' : "Sender's",
            errors: _errors,
            errorPrefix: 's',
            onChanged: () => setState(() {}),
          ),

          // Divider arrow
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 18),
            child: Row(children: [
              const Expanded(child: Divider(color: AppColors.border)),
              Container(
                  width: 32,
                  height: 32,
                  margin: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                      color: AppColors.muted,
                      shape: BoxShape.circle),
                  child: const Icon(Icons.arrow_downward_rounded,
                      size: 16, color: AppColors.textHint)),
              const Expanded(child: Divider(color: AppColors.border)),
            ]),
          ),

          // Recipient
          _ContactSection(
            dot: AppColors.orange,
            title: isSending ? "RECIPIENT'S DETAILS" : 'YOUR DELIVERY DETAILS',
            info: widget.draft.recipient,
            prefix: isSending ? "Recipient's" : 'Your',
            errors: _errors,
            errorPrefix: 'r',
            onChanged: () => setState(() {}),
          ),

        ],
    );
  }
}

class _ContactSection extends StatelessWidget {
  final Color dot;
  final String title;
  final _ContactInfo info;
  final String prefix;
  final Map<String, String> errors;
  final String errorPrefix;
  final VoidCallback onChanged;
  const _ContactSection({
    required this.dot,
    required this.title,
    required this.info,
    required this.prefix,
    required this.errors,
    required this.errorPrefix,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(width: 10, height: 10,
                decoration: BoxDecoration(color: dot, shape: BoxShape.circle)),
            const SizedBox(width: 8),
            Text(title, style: GoogleFonts.outfit(
                fontSize: 11, fontWeight: FontWeight.w700,
                color: AppColors.textSecondary, letterSpacing: 0.8)),
          ]),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                AppTextField(
                  hint: '$prefix name',
                  icon: Icons.person_outline_rounded,
                  initialValue: info.name,
                  onChanged: (v) { info.name = v; onChanged(); },
                  error: errors['$errorPrefix.name'],
                  height: 48,
                ),
                const SizedBox(height: 10),
                AppTextField(
                  hint: '24 000 0000',
                  prefix: const PhonePrefix(),
                  initialValue: info.phone,
                  onChanged: (v) { info.phone = v; onChanged(); },
                  keyboardType: TextInputType.phone,
                  inputFormatters: const [GhanaPhoneFormatter()],
                  error: errors['$errorPrefix.phone'],
                  height: 48,
                ),
                const SizedBox(height: 10),
                AddressAutocompleteField(
                  hint: 'Enter address',
                  initialValue: info.address,
                  onChanged: (v) {
                    info.address = v;
                    // Typed text invalidates previously resolved coords
                    info.lat = null;
                    info.lng = null;
                    onChanged();
                  },
                  onResolved: (place) {
                    info.address = place.address;
                    info.lat = place.lat;
                    info.lng = place.lng;
                    onChanged();
                  },
                  error: errors['$errorPrefix.address'],
                  height: 48,
                ),
                const SizedBox(height: 10),
                // Quick select
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Quick select',
                      style: GoogleFonts.dmSans(
                          fontSize: 12, color: AppColors.textMuted)),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Wrap(
                  spacing: 6,
                  children: _savedLocations.map((loc) => GestureDetector(
                    onTap: () { info.address = loc.full; onChanged(); },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.border),
                        color: AppColors.surface,
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.location_on_outlined,
                            size: 12, color: dot),
                        const SizedBox(width: 4),
                        Text(loc.label,
                            style: GoogleFonts.dmSans(
                                fontSize: 12, color: AppColors.textSecondary)),
                      ]),
                    ),
                  )).toList(),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
}

// ─── Step 3: Details ──────────────────────────────────────────────────────────

class _DetailsStep extends StatefulWidget {
  final _Draft draft;
  final VoidCallback onNext;
  final VoidCallback rebuild;
  const _DetailsStep({required this.draft, required this.onNext, required this.rebuild});

  @override
  State<_DetailsStep> createState() => _DetailsStepState();
}

class _DetailsStepState extends State<_DetailsStep> {
  late final TextEditingController _refCtr;
  late final TextEditingController _instrCtr;
  late final TextEditingController _valueCtr;

  @override
  void initState() {
    super.initState();
    _refCtr   = TextEditingController(text: widget.draft.reference);
    _instrCtr = TextEditingController(text: widget.draft.instructions);
    _valueCtr = TextEditingController(text: widget.draft.packageValue);
  }

  @override
  void dispose() {
    _refCtr.dispose();
    _instrCtr.dispose();
    _valueCtr.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final draft = widget.draft;

    return _StepShell(
      cta: _OrangeBtn(label: 'Continue', onTap: widget.onNext),
      children: [
          // Section title
          Row(children: [
            Container(width: 32, height: 32,
                decoration: BoxDecoration(
                  color: AppColors.navy,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.inventory_2_outlined,
                    size: 16, color: Colors.white)),
            const SizedBox(width: 10),
            Text('Delivery Items / Cash On Delivery',
                style: GoogleFonts.outfit(
                    fontSize: 15, fontWeight: FontWeight.w700,
                    color: AppColors.navy)),
          ]),
          const SizedBox(height: 14),

          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Reference
                _DetailsLabel('Reference', sub: 'e.g. order number'),
                const SizedBox(height: 6),
                AppTextField(
                  controller: _refCtr,
                  hint: 'eg. 10000',
                  onChanged: (v) => draft.reference = v,
                  height: 50,
                ),

                const SizedBox(height: 14),

                // Instructions
                _DetailsLabel('Instruction', sub: '(Optional)'),
                const SizedBox(height: 6),
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border, width: 2),
                    color: AppColors.surface,
                  ),
                  child: TextField(
                    controller: _instrCtr,
                    maxLines: 3,
                    style: GoogleFonts.dmSans(
                        fontSize: 14, color: AppColors.textPrimary),
                    decoration: InputDecoration(
                      hintText: 'Enter extra instruction',
                      hintStyle: GoogleFonts.dmSans(
                          fontSize: 14, color: AppColors.textPlaceholder),
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: const EdgeInsets.all(14),
                    ),
                    onChanged: (v) => draft.instructions = v,
                  ),
                ),

                const SizedBox(height: 14),

                // Package value
                _DetailsLabel('Package value'),
                const SizedBox(height: 6),
                AppTextField(
                  controller: _valueCtr,
                  hint: '0.00',
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  onChanged: (v) => draft.packageValue = v,
                  height: 50,
                  prefix: Container(
                    padding: const EdgeInsets.only(right: 8),
                    decoration: const BoxDecoration(
                      border: Border(
                          right: BorderSide(
                              color: AppColors.border, width: 1)),
                    ),
                    child: Text('GHS',
                        style: GoogleFonts.outfit(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary)),
                  ),
                ),

                const SizedBox(height: 14),

                // Package size
                _DetailsLabel('Package size'),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  height: 50,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border, width: 2),
                    color: AppColors.surface,
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: draft.packageSize,
                      isExpanded: true,
                      style: GoogleFonts.dmSans(
                          fontSize: 14, color: AppColors.textPrimary),
                      icon: const Icon(Icons.keyboard_arrow_down_rounded,
                          color: AppColors.textHint),
                      items: _sizes.entries.map((e) => DropdownMenuItem(
                        value: e.key,
                        child: Text('${e.value.icon} ${e.value.label} — ${e.value.desc}'),
                      )).toList(),
                      onChanged: (v) {
                        if (v != null) { draft.packageSize = v; setState(() {}); }
                      },
                    ),
                  ),
                ),

                const SizedBox(height: 14),

                // Items table
                _DetailsLabel('Items'),
                const SizedBox(height: 8),

                // Column headers
                Row(children: [
                  for (final h in ['Name', 'Qty', 'Weight', ''])
                    Expanded(
                      flex: h == 'Name' ? 5 : h == '' ? 1 : 2,
                      child: Text(h,
                          style: GoogleFonts.outfit(
                              fontSize: 11, fontWeight: FontWeight.w600,
                              color: AppColors.textHint, letterSpacing: 0.8)),
                    ),
                ]),
                const SizedBox(height: 6),

                ...draft.items.map((item) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(children: [
                    // Name
                    Expanded(
                      flex: 5,
                      child: AppTextField(
                        hint: 'Item name',
                        initialValue: item.name,
                        onChanged: (v) => item.name = v,
                        height: 44,
                      ),
                    ),
                    const SizedBox(width: 6),
                    // Qty
                    Expanded(
                      flex: 2,
                      child: AppTextField(
                        hint: '1',
                        initialValue: item.quantity,
                        onChanged: (v) => item.quantity = v,
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        height: 44,
                      ),
                    ),
                    const SizedBox(width: 6),
                    // Weight dropdown
                    Expanded(
                      flex: 2,
                      child: Container(
                        height: 44,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.border, width: 2),
                          color: AppColors.surface,
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: item.weight.isEmpty ? null : item.weight,
                            hint: Text('kg',
                                style: GoogleFonts.dmSans(
                                    fontSize: 12, color: AppColors.textHint)),
                            isExpanded: true,
                            style: GoogleFonts.dmSans(
                                fontSize: 12, color: AppColors.textPrimary),
                            icon: const Icon(Icons.keyboard_arrow_down_rounded,
                                size: 14, color: AppColors.textHint),
                            items: _weightOptions.map((w) => DropdownMenuItem(
                                value: w,
                                child: Text(w, overflow: TextOverflow.ellipsis))).toList(),
                            onChanged: (v) {
                              if (v != null) { item.weight = v; setState(() {}); }
                            },
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    // Remove
                    Expanded(
                      flex: 1,
                      child: GestureDetector(
                        onTap: draft.items.length > 1
                            ? () => setState(() => draft.items.remove(item))
                            : null,
                        child: Container(
                          height: 44,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Icon(
                            Icons.delete_outline_rounded,
                            size: 16,
                            color: draft.items.length > 1
                                ? AppColors.error
                                : AppColors.textPlaceholder,
                          ),
                        ),
                      ),
                    ),
                  ]),
                )),

                // Add item
                GestureDetector(
                  onTap: () => setState(() => draft.items.add(
                      _Item(id: DateTime.now().millisecondsSinceEpoch.toString()))),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: AppColors.border,
                          width: 2,
                          style: BorderStyle.solid),
                    ),
                    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      const Icon(Icons.add_rounded,
                          size: 16, color: AppColors.textMuted),
                      const SizedBox(width: 6),
                      Text('Add another item',
                          style: GoogleFonts.dmSans(
                              fontSize: 13, fontWeight: FontWeight.w600,
                              color: AppColors.textMuted)),
                    ]),
                  ),
                ),
              ],
            ),
          ),

        ],
    );
  }
}

// ─── Step 4: Delivery Options ─────────────────────────────────────────────────

class _OptionsStep extends StatefulWidget {
  final _Draft draft;
  final VoidCallback onNext;
  final int price;
  final VoidCallback rebuild;
  const _OptionsStep({required this.draft, required this.onNext, required this.price, required this.rebuild});

  @override
  State<_OptionsStep> createState() => _OptionsStepState();
}

class _OptionsStepState extends State<_OptionsStep> {
  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final tomorrow = today.add(const Duration(days: 1));

    final pickupDays = [
      (value: 'today', label: 'Pickup Today',
        sub: _fmtDate(today), icon: '📅'),
      (value: 'tomorrow', label: 'Pickup Tomorrow',
        sub: _fmtDate(tomorrow), icon: '🗓'),
      (value: 'custom', label: 'Choose a Date',
        sub: widget.draft.customDate.isEmpty
            ? 'Pick a custom day'
            : widget.draft.customDate,
        icon: '📆'),
    ];

    return _StepShell(
      cta: _OrangeBtn(label: 'Get Price Estimate', onTap: widget.onNext),
      children: [
          // Pickup day
          Text('SELECT A PICKUP DAY',
              style: GoogleFonts.outfit(
                  fontSize: 11, fontWeight: FontWeight.w700,
                  color: AppColors.textHint, letterSpacing: 1.2)),
          const SizedBox(height: 10),
          ...pickupDays.map((d) {
            final sel = widget.draft.pickupDay == d.value;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: GestureDetector(
                onTap: () => setState(() => widget.draft.pickupDay = d.value),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: sel ? AppColors.navyLight : AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                        color: sel ? AppColors.navy : AppColors.border,
                        width: 2),
                  ),
                  child: Row(children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: sel ? AppColors.navy : AppColors.muted,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Center(
                          child: Text(d.icon,
                              style: const TextStyle(fontSize: 18))),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(d.label,
                              style: GoogleFonts.outfit(
                                  fontSize: 14, fontWeight: FontWeight.w600,
                                  color: sel ? AppColors.navy : AppColors.textPrimary)),
                          Text(d.sub,
                              style: GoogleFonts.dmSans(
                                  fontSize: 12, color: AppColors.textHint)),
                        ],
                      ),
                    ),
                    Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: sel ? AppColors.navy : Colors.transparent,
                        border: Border.all(
                            color: sel ? AppColors.navy : AppColors.border,
                            width: 2),
                      ),
                      child: sel
                          ? const Icon(Icons.circle,
                              size: 8, color: Colors.white)
                          : null,
                    ),
                  ]),
                ),
              ),
            );
          }),

          // Inline calendar — shown when "Choose a Date" is selected
          if (widget.draft.pickupDay == 'custom') ...[
            const SizedBox(height: 4),
            _CalendarPicker(
              selected: _parseCustomDate(widget.draft.customDate),
              onSelect: (d) => setState(() =>
                  widget.draft.customDate = _fmtDate(d)),
            ),
          ],

          const SizedBox(height: 16),

          // Delivery type
          Text('SELECT A DELIVERY OPTION',
              style: GoogleFonts.outfit(
                  fontSize: 11, fontWeight: FontWeight.w700,
                  color: AppColors.textHint, letterSpacing: 1.2)),
          const SizedBox(height: 10),

          ..._deliveryTypes.entries.map((e) {
            final type = e.key;
            final cfg = e.value;
            final basePrice = _sizes[widget.draft.packageSize]?.price ?? 28;
            final price = basePrice + cfg.price;
            final sel = widget.draft.deliveryType == type;

            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GestureDetector(
                onTap: () => setState(() => widget.draft.deliveryType = type),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: sel ? AppColors.orangeLight : AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                        color: sel ? AppColors.orange : AppColors.border,
                        width: 2),
                  ),
                  child: Row(children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: sel ? AppColors.orange : AppColors.muted,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Center(
                          child: Text(cfg.icon,
                              style: const TextStyle(fontSize: 22))),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(cfg.label,
                              style: GoogleFonts.outfit(
                                  fontSize: 14, fontWeight: FontWeight.w700,
                                  color: sel
                                      ? AppColors.orange
                                      : AppColors.textPrimary)),
                          Text(cfg.desc,
                              style: GoogleFonts.dmSans(
                                  fontSize: 12, color: AppColors.textMuted)),
                          Text('Nationwide',
                              style: GoogleFonts.dmSans(
                                  fontSize: 11, color: AppColors.textHint)),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('GH₵ $price',
                            style: GoogleFonts.outfit(
                                fontSize: 16, fontWeight: FontWeight.w700,
                                color: sel
                                    ? AppColors.orange
                                    : AppColors.textPrimary)),
                        if (sel)
                          Container(
                            width: 20,
                            height: 20,
                            margin: const EdgeInsets.only(top: 4),
                            decoration: const BoxDecoration(
                              color: AppColors.orange,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.check_rounded,
                                size: 12, color: Colors.white),
                          ),
                      ],
                    ),
                  ]),
                ),
              ),
            );
          }),

        ],
    );
  }

  String _fmtDate(DateTime d) {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${days[d.weekday - 1]}, ${d.day} ${months[d.month - 1]}';
  }

  // Parses the "Thu, 11 Jun" format produced by _fmtDate back to a DateTime.
  DateTime? _parseCustomDate(String s) {
    if (s.isEmpty) return null;
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final m = RegExp(r'(\d+) (\w+)$').firstMatch(s);
    if (m == null) return null;
    final day = int.tryParse(m.group(1)!);
    final month = months.indexOf(m.group(2)!) + 1;
    if (day == null || month == 0) return null;
    final now = DateTime.now();
    var d = DateTime(now.year, month, day);
    // If the date already passed this year, it must mean next year
    if (d.isBefore(DateTime(now.year, now.month, now.day))) {
      d = DateTime(now.year + 1, month, day);
    }
    return d;
  }
}

// ─── Inline calendar picker (Delivery Options step) ──────────────────────────

class _CalendarPicker extends StatefulWidget {
  final DateTime? selected;
  final ValueChanged<DateTime> onSelect;
  const _CalendarPicker({this.selected, required this.onSelect});

  @override
  State<_CalendarPicker> createState() => _CalendarPickerState();
}

class _CalendarPickerState extends State<_CalendarPicker> {
  late DateTime _month; // first day of displayed month

  static const _monthNames = ['January', 'February', 'March', 'April', 'May',
    'June', 'July', 'August', 'September', 'October', 'November', 'December'];
  static const _weekdays = ['Su', 'Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa'];

  @override
  void initState() {
    super.initState();
    final base = widget.selected ?? DateTime.now();
    _month = DateTime(base.year, base.month);
  }

  bool get _canGoBack {
    final now = DateTime.now();
    return _month.isAfter(DateTime(now.year, now.month));
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final todayDate = DateTime(now.year, now.month, now.day);

    final firstWeekday = _month.weekday % 7; // Sun = 0
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final cells = List<DateTime?>.generate(
      firstWeekday + daysInMonth,
      (i) => i < firstWeekday
          ? null
          : DateTime(_month.year, _month.month, i - firstWeekday + 1),
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.navy, width: 2),
      ),
      child: Column(
        children: [
          // Month header
          Row(
            children: [
              GestureDetector(
                onTap: _canGoBack
                    ? () => setState(() =>
                        _month = DateTime(_month.year, _month.month - 1))
                    : null,
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Icon(Icons.chevron_left_rounded,
                      size: 22,
                      color: _canGoBack
                          ? AppColors.navy
                          : AppColors.textPlaceholder),
                ),
              ),
              Expanded(
                child: Text(
                  '${_monthNames[_month.month - 1]} ${_month.year}',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.outfit(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.navy),
                ),
              ),
              GestureDetector(
                onTap: () => setState(() =>
                    _month = DateTime(_month.year, _month.month + 1)),
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: const Icon(Icons.chevron_right_rounded,
                      size: 22, color: AppColors.navy),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Weekday labels
          Row(
            children: _weekdays
                .map((d) => Expanded(
                      child: Center(
                        child: Text(d,
                            style: GoogleFonts.dmSans(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textHint)),
                      ),
                    ))
                .toList(),
          ),
          const SizedBox(height: 6),

          // Day grid
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7, childAspectRatio: 1.1),
            itemCount: cells.length,
            itemBuilder: (_, i) {
              final date = cells[i];
              if (date == null) return const SizedBox.shrink();

              final isPast = date.isBefore(todayDate);
              final isToday = date == todayDate;
              final isSelected = widget.selected != null &&
                  date == DateTime(widget.selected!.year,
                      widget.selected!.month, widget.selected!.day);

              return GestureDetector(
                onTap: isPast ? null : () => widget.onSelect(date),
                child: Center(
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isSelected ? AppColors.navy : Colors.transparent,
                      border: isToday && !isSelected
                          ? Border.all(color: AppColors.navy, width: 1.5)
                          : null,
                    ),
                    child: Center(
                      child: Text(
                        '${date.day}',
                        style: GoogleFonts.dmSans(
                          fontSize: 13,
                          fontWeight: isSelected || isToday
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: isSelected
                              ? Colors.white
                              : isPast
                                  ? AppColors.textPlaceholder
                                  : AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

// ─── Step 5: Estimate ─────────────────────────────────────────────────────────

class _EstimateStep extends StatelessWidget {
  final _Draft draft;
  final double price;
  final double? distanceKm;
  final bool quoting;
  final VoidCallback onNext;
  const _EstimateStep(
      {required this.draft,
      required this.price,
      this.distanceKm,
      this.quoting = false,
      required this.onNext});

  @override
  Widget build(BuildContext context) {
    final dtCfg = _deliveryTypes[draft.deliveryType]!;
    final namedItems = draft.items.where((i) => i.name.isNotEmpty).toList();

    return _StepShell(
      cta: _OrangeBtn(
          label: 'Confirm & Pay — GH₵ ${price.toStringAsFixed(2)}',
          onTap: onNext),
      children: [
          Text('Price estimate',
              style: GoogleFonts.outfit(
                  fontSize: 18, fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary)),
          const SizedBox(height: 4),
          Text('Confirmed rate — no hidden charges',
              style: GoogleFonts.dmSans(
                  fontSize: 13, color: AppColors.textHint)),
          const SizedBox(height: 16),

          // From/To summary
          _EstCard(child: Column(children: [
            _EstRoute(dot: AppColors.success, label: 'FROM',
                name: draft.sender.name,
                addr: draft.sender.address.split(',').first,
                phone: draft.sender.phone),
            const SizedBox(height: 12),
            _EstRoute(dot: AppColors.orange, label: 'TO',
                name: draft.recipient.name,
                addr: draft.recipient.address.split(',').first,
                phone: draft.recipient.phone),
          ])),
          const SizedBox(height: 12),

          // Price breakdown
          _EstCard(child: Column(children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text('Delivery fee',
                  style: GoogleFonts.dmSans(fontSize: 13, color: AppColors.textMuted)),
              Text('GH₵ ${price.toStringAsFixed(2)}',
                  style: GoogleFonts.dmSans(
                      fontSize: 13, fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary)),
            ]),
            if (distanceKm != null) ...[
              const SizedBox(height: 8),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text('Distance',
                    style: GoogleFonts.dmSans(
                        fontSize: 13, color: AppColors.textMuted)),
                Text('${distanceKm!.toStringAsFixed(1)} km',
                    style: GoogleFonts.dmSans(
                        fontSize: 13, fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary)),
              ]),
            ],
            const Divider(height: 20, color: AppColors.muted),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text('Total',
                  style: GoogleFonts.outfit(
                      fontSize: 15, fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary)),
              quoting
                  ? const SizedBox(
                      width: 22, height: 22,
                      child: CircularProgressIndicator(
                          strokeWidth: 2.5, color: AppColors.orange))
                  : Text('GH₵ ${price.toStringAsFixed(2)}',
                      style: GoogleFonts.outfit(
                          fontSize: 20, fontWeight: FontWeight.w700,
                          color: AppColors.orange)),
            ]),
          ])),
          const SizedBox(height: 12),

          // Items summary
          if (namedItems.isNotEmpty)
            _EstCard(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('ITEMS (${namedItems.length})',
                    style: GoogleFonts.outfit(
                        fontSize: 11, fontWeight: FontWeight.w700,
                        color: AppColors.textHint, letterSpacing: 0.8)),
                const SizedBox(height: 8),
                ...namedItems.map((it) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(it.name, style: GoogleFonts.dmSans(
                          fontSize: 13, color: AppColors.textSecondary)),
                      Text([
                        if (it.quantity.isNotEmpty) '×${it.quantity}',
                        if (it.weight.isNotEmpty) it.weight,
                      ].join(' · '), style: GoogleFonts.dmSans(
                          fontSize: 12, color: AppColors.textHint)),
                    ],
                  ),
                )),
                if (draft.reference.isNotEmpty) ...[
                  const Divider(height: 16, color: AppColors.muted),
                  Text('Ref: ${draft.reference}',
                      style: GoogleFonts.dmSans(
                          fontSize: 12, color: AppColors.textHint)),
                ],
              ],
            )),

          if (namedItems.isNotEmpty) const SizedBox(height: 12),

          // ETA box
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.orangeLight,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.orange.withValues(alpha: 0.2)),
            ),
            child: Row(children: [
              Text(dtCfg.icon, style: const TextStyle(fontSize: 24)),
              const SizedBox(width: 12),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${dtCfg.label} — Estimated delivery',
                    style: GoogleFonts.outfit(
                        fontSize: 13, fontWeight: FontWeight.w600,
                        color: AppColors.orangeDark)),
                Text(dtCfg.eta,
                    style: GoogleFonts.dmSans(
                        fontSize: 12,
                        color: AppColors.orangeDark.withValues(alpha: 0.7))),
              ]),
            ]),
          ),

        ],
    );
  }
}

// ─── Step 6: Payment ──────────────────────────────────────────────────────────

class _PaymentStep extends StatefulWidget {
  final double price;
  final Future<void> Function() onConfirm;
  const _PaymentStep({required this.price, required this.onConfirm});

  @override
  State<_PaymentStep> createState() => _PaymentStepState();
}

class _PaymentStepState extends State<_PaymentStep> {
  String _method = 'momo';
  bool _loading = false;
  final _momoCtr = TextEditingController(text: '');

  @override
  void dispose() {
    _momoCtr.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _StepShell(
      cta: _buildPayCta(),
      children: [
          Text('Payment',
              style: GoogleFonts.outfit(
                  fontSize: 18, fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary)),
          const SizedBox(height: 4),
          Text('Choose your payment method',
              style: GoogleFonts.dmSans(fontSize: 13, color: AppColors.textHint)),
          const SizedBox(height: 20),

          // Method selector
          for (final m in [
            (id: 'momo', icon: '📱', label: 'Mobile Money',
              sub: 'MTN, Vodafone Cash, AirtelTigo'),
            (id: 'card', icon: '💳', label: 'Debit / Credit Card',
              sub: 'Visa, Mastercard'),
          ]) ...[
            GestureDetector(
              onTap: () => setState(() => _method = m.id),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: _method == m.id ? AppColors.orangeLight : AppColors.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                      color: _method == m.id ? AppColors.orange : AppColors.border,
                      width: 2),
                ),
                child: Row(children: [
                  Text(m.icon, style: const TextStyle(fontSize: 24)),
                  const SizedBox(width: 14),
                  Expanded(child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(m.label,
                          style: GoogleFonts.outfit(
                              fontSize: 14, fontWeight: FontWeight.w600,
                              color: _method == m.id
                                  ? AppColors.orange
                                  : AppColors.textPrimary)),
                      Text(m.sub,
                          style: GoogleFonts.dmSans(
                              fontSize: 12, color: AppColors.textHint)),
                    ],
                  )),
                  Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _method == m.id ? AppColors.orange : Colors.transparent,
                      border: Border.all(
                          color: _method == m.id ? AppColors.orange : AppColors.border,
                          width: 2),
                    ),
                    child: _method == m.id
                        ? const Icon(Icons.circle, size: 8, color: Colors.white)
                        : null,
                  ),
                ]),
              ),
            ),
            const SizedBox(height: 10),
          ],

          // MoMo number
          if (_method == 'momo') ...[
            const SizedBox(height: 6),
            Text('Mobile Money Number',
                style: GoogleFonts.outfit(
                    fontSize: 13, fontWeight: FontWeight.w600,
                    color: AppColors.navy)),
            const SizedBox(height: 6),
            AppTextField(
              controller: _momoCtr,
              hint: '24 000 0000',
              prefix: const PhonePrefix(),
              keyboardType: TextInputType.phone,
              inputFormatters: const [GhanaPhoneFormatter()],
            ),
            const SizedBox(height: 8),
          ],
        ],
    );
  }

  // Bottom-anchored payment CTA: total, Pay Now button, security note.
  Widget _buildPayCta() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('Total to pay',
              style: GoogleFonts.dmSans(fontSize: 13, color: AppColors.textMuted)),
          Text('GH₵ ${widget.price.toStringAsFixed(2)}',
              style: GoogleFonts.outfit(
                  fontSize: 18, fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary)),
        ]),
        const SizedBox(height: 14),
        GestureDetector(
          onTap: _loading
              ? null
              : () async {
                  setState(() => _loading = true);
                  await widget.onConfirm();
                  if (mounted) setState(() => _loading = false);
                },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 18),
            decoration: BoxDecoration(
              color: _loading
                  ? AppColors.orange.withValues(alpha: 0.6)
                  : AppColors.orange,
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: AppColors.orange.withValues(alpha: 0.18),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Center(
              child: _loading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.credit_card_rounded,
                          size: 18, color: Colors.white),
                      const SizedBox(width: 8),
                      Text('Pay Now',
                          style: GoogleFonts.outfit(
                              fontSize: 15, fontWeight: FontWeight.w600,
                              color: Colors.white)),
                    ]),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text('🔒 Secured by Pounds Logistics Payment',
            style: GoogleFonts.dmSans(
                fontSize: 11, color: AppColors.textHint)),
      ],
    );
  }
}

// ─── Shared mini-widgets ──────────────────────────────────────────────────────

/// Wizard step layout: scrollable content + bottom-anchored CTA above the
/// safe area. Matches the Figma bottom-CTA pattern on every step.
class _StepShell extends StatelessWidget {
  final List<Widget> children;
  final Widget cta;
  const _StepShell({required this.children, required this.cta});

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: children,
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 12, 22, 16),
              child: cta,
            ),
          ),
        ],
      );
}

class _OrangeBtn extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _OrangeBtn({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 18),
          decoration: BoxDecoration(
            color: AppColors.orange,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: AppColors.orange.withValues(alpha: 0.18),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Center(
            child: Text(label,
                style: GoogleFonts.outfit(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: Colors.white)),
          ),
        ),
      );
}
class _DetailsLabel extends StatelessWidget {
  final String text;
  final String? sub;
  const _DetailsLabel(this.text, {this.sub});

  @override
  Widget build(BuildContext context) => Row(children: [
        Text(text,
            style: GoogleFonts.outfit(
                fontSize: 13, fontWeight: FontWeight.w600,
                color: AppColors.textSecondary)),
        if (sub != null) ...[
          const SizedBox(width: 4),
          Text(sub!,
              style: GoogleFonts.dmSans(
                  fontSize: 12, color: AppColors.textHint)),
        ],
      ]);
}

class _EstCard extends StatelessWidget {
  final Widget child;
  const _EstCard({required this.child});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
        ),
        child: child,
      );
}

class _EstRoute extends StatelessWidget {
  final Color dot;
  final String label;
  final String name;
  final String addr;
  final String phone;
  const _EstRoute({required this.dot, required this.label,
    required this.name, required this.addr, required this.phone});

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 10,
            height: 10,
            margin: const EdgeInsets.only(top: 3),
            decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Text(label,
                      style: GoogleFonts.outfit(
                          fontSize: 10, fontWeight: FontWeight.w700,
                          color: AppColors.textHint, letterSpacing: 0.8)),
                  const SizedBox(width: 6),
                  Text(name,
                      style: GoogleFonts.outfit(
                          fontSize: 13, fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary)),
                ]),
                Text(addr,
                    style: GoogleFonts.dmSans(
                        fontSize: 12, color: AppColors.textMuted)),
                Text(phone,
                    style: GoogleFonts.dmSans(
                        fontSize: 11, color: AppColors.textHint)),
              ],
            ),
          ),
        ],
      );
}
