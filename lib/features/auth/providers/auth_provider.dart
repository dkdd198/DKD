import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../services/auth_service.dart';
import '../../../services/messaging_service.dart';
import '../../order/models/user_model.dart';

final authServiceProvider = Provider<AuthService>((ref) => AuthService());

final authStateProvider = StreamProvider<User?>((ref) {
  return ref.watch(authServiceProvider).authStateChanges;
});

final currentUserProfileProvider = FutureProvider<UserModel?>((ref) async {
  final authState = await ref.watch(authStateProvider.future);
  if (authState == null) return null;
  return ref.read(authServiceProvider).getCurrentUserProfile();
});

class AuthNotifier extends StateNotifier<AsyncValue<UserModel?>> {
  final AuthService _authService;

  AuthNotifier(this._authService) : super(const AsyncValue.data(null));

  Future<void> signInWithGoogle() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _authService.signInWithGoogle());
  }

  Future<void> signInWithApple() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _authService.signInWithApple());
  }

  Future<void> signInWithEmail(String email, String password) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
        () => _authService.signInWithEmail(email, password));
  }

  Future<void> registerWithEmail(
      String email, String password, String displayName) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
        () => _authService.registerWithEmail(email, password, displayName));
  }

  Future<void> signOut() async {
    // Drop this device's push token while we still have write permission.
    await MessagingService.instance.unregister();
    await _authService.signOut();
    state = const AsyncValue.data(null);
  }
}

final authNotifierProvider =
    StateNotifierProvider<AuthNotifier, AsyncValue<UserModel?>>((ref) {
  return AuthNotifier(ref.watch(authServiceProvider));
});

class PhoneAuthNotifier extends StateNotifier<PhoneAuthState> {
  final AuthService _authService;

  PhoneAuthNotifier(this._authService) : super(const PhoneAuthInitial());

  Future<void> sendCode(String phoneNumber) async {
    state = const PhoneAuthLoading();
    await _authService.sendPhoneVerification(
      phoneNumber,
      onCodeSent: (verificationId) =>
          state = PhoneCodeSent(verificationId),
      onFailed: (e) => state = PhoneAuthError(e.message ?? 'Error'),
      onAutoVerify: (credential) async {
        state = const PhoneAuthLoading();
        try {
          final user = await _authService.signInWithPhoneCode(
              credential.verificationId!, credential.smsCode!);
          state = PhoneVerified(user);
        } catch (e) {
          state = PhoneAuthError(e.toString());
        }
      },
    );
  }

  Future<void> verifyCode(String verificationId, String code) async {
    state = const PhoneAuthLoading();
    try {
      final user = await _authService.signInWithPhoneCode(verificationId, code);
      state = PhoneVerified(user);
    } catch (e) {
      state = PhoneAuthError(e.toString());
    }
  }
}

final phoneAuthProvider =
    StateNotifierProvider<PhoneAuthNotifier, PhoneAuthState>((ref) {
  return PhoneAuthNotifier(ref.watch(authServiceProvider));
});

sealed class PhoneAuthState {
  const PhoneAuthState();
}

class PhoneAuthInitial extends PhoneAuthState {
  const PhoneAuthInitial();
}

class PhoneAuthLoading extends PhoneAuthState {
  const PhoneAuthLoading();
}

class PhoneCodeSent extends PhoneAuthState {
  final String verificationId;
  const PhoneCodeSent(this.verificationId);
}

class PhoneVerified extends PhoneAuthState {
  final UserModel user;
  const PhoneVerified(this.user);
}

class PhoneAuthError extends PhoneAuthState {
  final String message;
  const PhoneAuthError(this.message);
}
