import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:gap/gap.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/constants/app_constants.dart';
import '../providers/auth_provider.dart';

class PhoneAuthScreen extends ConsumerStatefulWidget {
  const PhoneAuthScreen({super.key});

  @override
  ConsumerState<PhoneAuthScreen> createState() => _PhoneAuthScreenState();
}

class _PhoneAuthScreenState extends ConsumerState<PhoneAuthScreen> {
  final _phoneCtrl = TextEditingController();
  final _codeCtrl = TextEditingController();
  String? _verificationId;
  bool _codeSent = false;

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _codeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(phoneAuthProvider);

    ref.listen(phoneAuthProvider, (_, next) {
      if (next is PhoneCodeSent) {
        setState(() {
          _verificationId = next.verificationId;
          _codeSent = true;
        });
      } else if (next is PhoneVerified) {
        context.go(AppRoutes.home);
      } else if (next is PhoneAuthError) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(next.message), backgroundColor: AppColors.error),
        );
      }
    });

    final isLoading = state is PhoneAuthLoading;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Phone sign in'),
        leading: BackButton(
          onPressed: () {
            if (_codeSent) {
              setState(() => _codeSent = false);
            } else {
              context.pop();
            }
          },
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _codeSent ? 'Enter the code' : 'Your phone number',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const Gap(8),
              Text(
                _codeSent
                    ? 'We sent a 6-digit code to ${_phoneCtrl.text}'
                    : 'We\'ll send you a one-time verification code',
                style: Theme.of(context)
                    .textTheme
                    .bodyLarge
                    ?.copyWith(color: AppColors.textSecondary),
              ),
              const Gap(32),
              if (!_codeSent) ...[
                TextFormField(
                  controller: _phoneCtrl,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(
                    labelText: 'Phone number',
                    prefixIcon: Icon(Icons.phone_outlined),
                    hintText: '+1 234 567 8900',
                  ),
                ),
                const Gap(24),
                ElevatedButton(
                  onPressed: isLoading
                      ? null
                      : () => ref
                          .read(phoneAuthProvider.notifier)
                          .sendCode(_phoneCtrl.text.trim()),
                  child: isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : const Text('Send code'),
                ),
              ] else ...[
                TextFormField(
                  controller: _codeCtrl,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  maxLength: 6,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        letterSpacing: 8,
                        fontWeight: FontWeight.w600,
                      ),
                  decoration: const InputDecoration(
                    counterText: '',
                    hintText: '000000',
                  ),
                  onChanged: (v) {
                    if (v.length == 6 && _verificationId != null) {
                      ref.read(phoneAuthProvider.notifier).verifyCode(
                            _verificationId!,
                            v,
                          );
                    }
                  },
                ),
                const Gap(24),
                ElevatedButton(
                  onPressed: isLoading || _codeCtrl.text.length != 6
                      ? null
                      : () => ref.read(phoneAuthProvider.notifier).verifyCode(
                            _verificationId!,
                            _codeCtrl.text,
                          ),
                  child: isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : const Text('Verify'),
                ),
                TextButton(
                  onPressed: isLoading
                      ? null
                      : () => ref
                          .read(phoneAuthProvider.notifier)
                          .sendCode(_phoneCtrl.text.trim()),
                  child: const Text('Resend code'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
