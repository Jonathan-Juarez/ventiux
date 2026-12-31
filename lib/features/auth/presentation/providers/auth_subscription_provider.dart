import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/config/app_env.dart';
import '../../../../core/database/database_helper.dart';
import '../../../customers/presentation/providers/customer_provider.dart';
import '../../../products/presentation/providers/product_riverpod.dart';
import '../../../sales/presentation/providers/sale_riverpod.dart';
import '../../../settings/presentation/providers/settings_provider.dart';

const _cachedSubKey = 'ventiux_cached_subscription';
const _secureStorage = FlutterSecureStorage();

class SubscriptionInfo {
  final String status;
  final DateTime trialEndsAt;
  final DateTime? currentPeriodEnd;
  final DateTime lastVerifiedAt;

  const SubscriptionInfo({
    required this.status,
    required this.trialEndsAt,
    this.currentPeriodEnd,
    required this.lastVerifiedAt,
  });

  bool get isActive => status == 'active';
  bool get isTrialing => status == 'trialing';
  DateTime get validUntil => isActive ? (currentPeriodEnd ?? trialEndsAt) : trialEndsAt;

  bool get isClockRolledBack => DateTime.now().toUtc().isBefore(lastVerifiedAt.toUtc().subtract(const Duration(minutes: 5)));

  bool get isOfflineGraceExpired =>
      DateTime.now().toUtc().difference(lastVerifiedAt.toUtc()).inDays >= AppEnv.offlineGraceDays;

  bool get hasAccess {
    if (status == 'canceled' || status == 'past_due') return false;
    if (isClockRolledBack || isOfflineGraceExpired) return false;
    return !DateTime.now().toUtc().isAfter(validUntil.toUtc());
  }

  int get daysRemaining {
    final diff = validUntil.toUtc().difference(DateTime.now().toUtc());
    if (diff.isNegative) return 0;
    return (diff.inHours / 24).ceil();
  }

  Map<String, dynamic> toJson() => {
        'status': status,
        'trial_ends_at': trialEndsAt.toUtc().toIso8601String(),
        'current_period_end': currentPeriodEnd?.toUtc().toIso8601String(),
        'last_verified_at': lastVerifiedAt.toUtc().toIso8601String(),
      };

  factory SubscriptionInfo.fromJson(Map<String, dynamic> json, {DateTime? verifiedAt}) {
    final trialRaw = json['trial_ends_at'] as String?;
    final periodRaw = json['current_period_end'] as String?;
    final lastRaw = json['last_verified_at'] as String?;
    return SubscriptionInfo(
      status: (json['status'] as String?) ?? 'canceled',
      trialEndsAt: trialRaw != null ? DateTime.parse(trialRaw).toUtc() : DateTime.now().toUtc(),
      currentPeriodEnd: periodRaw != null ? DateTime.tryParse(periodRaw)?.toUtc() : null,
      lastVerifiedAt: verifiedAt ?? (lastRaw != null ? DateTime.parse(lastRaw).toUtc() : DateTime.now().toUtc()),
    );
  }
}

class AuthSubscriptionState {
  final bool isInitializing;
  final bool isBusy;
  final String? userId;
  final String? email;
  final SubscriptionInfo? subscription;
  final String? errorMessage;

  const AuthSubscriptionState({
    this.isInitializing = true,
    this.isBusy = false,
    this.userId,
    this.email,
    this.subscription,
    this.errorMessage,
  });

  bool get isSignedIn => userId != null;
  bool get hasAccess => isSignedIn && (subscription?.hasAccess ?? false);

  AuthSubscriptionState copyWith({
    bool? isInitializing,
    bool? isBusy,
    String? userId,
    String? email,
    SubscriptionInfo? subscription,
    String? errorMessage,
    bool clearSession = false,
    bool clearError = false,
  }) {
    return AuthSubscriptionState(
      isInitializing: isInitializing ?? this.isInitializing,
      isBusy: isBusy ?? this.isBusy,
      userId: clearSession ? null : (userId ?? this.userId),
      email: clearSession ? null : (email ?? this.email),
      subscription: clearSession ? null : (subscription ?? this.subscription),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

// Gestiona sesión con Google, prueba real de 7 días y verificación offline segura
class AuthSubscriptionNotifier extends Notifier<AuthSubscriptionState> {
  SupabaseClient get _client => Supabase.instance.client;

  @override
  AuthSubscriptionState build() {
    try {
      final user = _client.auth.currentUser;
      if (user == null) return const AuthSubscriptionState(isInitializing: false);
      Future.microtask(() => _bootstrap(user));
      return AuthSubscriptionState(isInitializing: true, userId: user.id, email: user.email);
    } catch (_) {
      return const AuthSubscriptionState(isInitializing: false);
    }
  }

  Future<void> _activateUserScope(String? userId) async {
    await DatabaseHelper.instance.switchUser(userId);
    await ref.read(settingsProvider.notifier).switchUser(userId);
    ref.invalidate(productProvider);
    ref.invalidate(customerProvider);
    ref.invalidate(saleProvider);
  }

  Future<void> _bootstrap(User user) async {
    try {
      await _activateUserScope(user.id);
      final cached = await _readCachedSubscription();
      state = state.copyWith(
        isInitializing: false,
        userId: user.id,
        email: user.email,
        subscription: cached,
      );
      await refreshSubscription();
    } catch (_) {
      state = state.copyWith(isInitializing: false);
    }
  }

  Future<SubscriptionInfo?> _readCachedSubscription() async {
    final raw = await _secureStorage.read(key: _cachedSubKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      return SubscriptionInfo.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> _saveCachedSubscription(SubscriptionInfo info) =>
      _secureStorage.write(key: _cachedSubKey, value: jsonEncode(info.toJson()));

  Future<void> signInWithGoogle() async {
    if (AppEnv.googleWebClientId.trim().isEmpty) {
      state = state.copyWith(
        errorMessage: 'Falta configurar GOOGLE_WEB_CLIENT_ID para iniciar sesión con Google.',
      );
      return;
    }
    state = state.copyWith(isBusy: true, clearError: true);
    try {
      final googleSignIn = GoogleSignIn(serverClientId: AppEnv.googleWebClientId.trim());
      final googleUser = await googleSignIn.signIn();
      if (googleUser == null) {
        state = state.copyWith(isBusy: false);
        return;
      }
      final googleAuth = await googleUser.authentication;
      final idToken = googleAuth.idToken;
      if (idToken == null) {
        state = state.copyWith(isBusy: false, errorMessage: 'No se pudo obtener el token de Google.');
        return;
      }
      final res = await _client.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
        accessToken: googleAuth.accessToken,
      );
      final user = res.user;
      if (user == null) {
        state = state.copyWith(isBusy: false, errorMessage: 'No se pudo iniciar sesión.');
        return;
      }
      await _activateUserScope(user.id);
      state = state.copyWith(userId: user.id, email: user.email);
      await refreshSubscription();
    } catch (_) {
      state = state.copyWith(isBusy: false, errorMessage: 'Error al iniciar sesión con Google. Verifica tu conexión.');
    }
  }

  Future<bool> refreshSubscription() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return false;
    state = state.copyWith(isBusy: true, clearError: true);
    try {
      final row = await _client
          .from('user_subscriptions')
          .select('status, trial_ends_at, current_period_end')
          .eq('user_id', userId)
          .maybeSingle();
      if (row == null) {
        state = state.copyWith(
          isBusy: false,
          errorMessage: 'No se encontró tu suscripción. Intenta de nuevo en unos segundos.',
        );
        return false;
      }
      final info = SubscriptionInfo.fromJson(row, verifiedAt: DateTime.now().toUtc());
      await _saveCachedSubscription(info);
      state = state.copyWith(isBusy: false, subscription: info, clearError: true);
      return info.hasAccess;
    } catch (_) {
      state = state.copyWith(
        isBusy: false,
        errorMessage: 'Sin conexión para verificar tu membresía.',
      );
      return state.hasAccess;
    }
  }

  Future<bool> openStripeCheckout() async {
    final userId = state.userId;
    if (userId == null) return false;
    final baseUri = Uri.tryParse(AppEnv.stripePaymentLink);
    if (baseUri == null || baseUri.scheme != 'https' || !baseUri.host.endsWith('stripe.com')) {
      return false;
    }
    final checkoutUri = baseUri.replace(
      queryParameters: {
        ...baseUri.queryParameters,
        'client_reference_id': userId,
        if (state.email != null && state.email!.isNotEmpty) 'prefilled_email': state.email!,
      },
    );
    return launchUrl(checkoutUri, mode: LaunchMode.externalApplication);
  }

  Future<void> signOut() async {
    state = state.copyWith(isBusy: true, clearError: true);
    try {
      await GoogleSignIn().signOut();
    } catch (_) {}
    try {
      await _client.auth.signOut();
    } catch (_) {}
    await _secureStorage.delete(key: _cachedSubKey);
    await _activateUserScope(null);
    state = const AuthSubscriptionState(isInitializing: false);
  }

  // Elimina cuenta en Supabase, copia en nube, suscripción Stripe y datos locales
  Future<bool> deleteAccountPermanently() async {
    final userId = state.userId;
    if (userId == null) return false;
    state = state.copyWith(isBusy: true, clearError: true);
    try {
      final res = await _client.functions.invoke('delete-account');
      if (res.status != 200) {
        state = state.copyWith(
          isBusy: false,
          errorMessage: 'No se pudo eliminar la cuenta. Verifica tu conexión e intenta de nuevo.',
        );
        return false;
      }
      await DatabaseHelper.instance.deleteUserDatabase(userId);
      await ref.read(settingsProvider.notifier).clearUserPrefs(userId);
      await signOut();
      return true;
    } catch (_) {
      state = state.copyWith(
        isBusy: false,
        errorMessage: 'No se pudo eliminar la cuenta. Verifica tu conexión e intenta de nuevo.',
      );
      return false;
    }
  }
}

final authSubscriptionProvider =
    NotifierProvider<AuthSubscriptionNotifier, AuthSubscriptionState>(AuthSubscriptionNotifier.new);
