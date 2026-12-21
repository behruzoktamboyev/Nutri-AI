import 'dart:async';

import 'package:flutter/material.dart';

import '../core/mock/mock_store.dart';
import '../core/network/api_exception.dart';
import '../features/auth/domain/auth_diagnostics.dart';
import '../features/auth/models/auth_models.dart';
import '../features/profile/models/profile_models.dart';
import 'app_dependencies.dart';

enum SessionStatus {
  initializing,
  unauthenticated,
  needsProfile,
  authenticated,
  failure,
}

class SessionController extends ChangeNotifier {
  SessionController(this._deps) {
    _themeMode = switch (_deps.preferencesStorage.readThemeMode()) {
      'dark' => ThemeMode.dark,
      'system' => ThemeMode.system,
      _ => ThemeMode.light,
    };
    final loc = _deps.preferencesStorage.readLocaleCode();
    _locale = Locale(switch (loc) {
      'en' => 'en',
      'ru' => 'ru',
      _ => 'uz',
    });
  }

  final AppDependencies _deps;

  SessionStatus _status = SessionStatus.initializing;
  AppUser? _user;
  UserProfile? _profile;
  ProfileProgress? _progress;
  int? _selectedDay;
  ThemeMode _themeMode = ThemeMode.light;
  Locale _locale = const Locale('uz');

  SessionStatus get status => _status;
  AppUser? get user => _user;
  UserProfile? get profile => _profile;
  ProfileProgress? get progress => _progress;
  bool get isPremium => _user?.isPremium ?? false;
  MockStore get store => _deps.store;
  ThemeMode get themeMode => _themeMode;
  Locale get locale => _locale;
  bool get hasCompletedOnboardingLocally {
    final user = _user;
    return user != null &&
        _deps.preferencesStorage.readOnboardingCompleted(user.id);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
    await _deps.preferencesStorage.writeThemeMode(switch (mode) {
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
      ThemeMode.light => 'light',
    });
  }

  Future<void> setLocale(Locale locale) async {
    final code = switch (locale.languageCode) {
      'en' => 'en',
      'ru' => 'ru',
      _ => 'uz',
    };
    if (_locale.languageCode == code) return;
    _locale = Locale(code);
    notifyListeners();
    await _deps.preferencesStorage.writeLocaleCode(code);
  }

  Future<void> initialize() async {
    _status = SessionStatus.initializing;
    notifyListeners();
    try {
      final token = await _deps.tokenStorage.readToken();
      if (token == null || token.isEmpty) {
        _status = SessionStatus.unauthenticated;
        notifyListeners();
        return;
      }
      final cachedUser = _deps.cache.readActiveUser();
      if (cachedUser != null) {
        final cachedProfile = _deps.cache.readProfile(cachedUser.id);
        if (cachedProfile != null) {
          _user = cachedUser;
          _deps.store.activeUserId = cachedUser.id;
          _profile = cachedProfile;
          _progress = _deps.cache.readProgress(cachedUser.id);
          _status = SessionStatus.authenticated;
          notifyListeners();
          unawaited(_refreshSessionInBackground());
          return;
        }
      }
      final user = await _deps.authRepository.me();
      _user = user;
      _deps.store.activeUserId = user.id;
      await _deps.cache.writeActiveUser(user);
      await _loadAuthenticatedState();
    } on ApiException catch (error) {
      if (error.isUnauthorized) {
        await _clearSessionState();
        _status = SessionStatus.unauthenticated;
        notifyListeners();
      } else {
        _status = SessionStatus.failure;
        notifyListeners();
      }
    } catch (_) {
      _status = SessionStatus.failure;
      notifyListeners();
    }
  }

  Future<void> _refreshSessionInBackground() async {
    final currentUser = _user;
    if (currentUser == null) return;
    try {
      final user = await _deps.authRepository.me();
      _user = user;
      _deps.store.activeUserId = user.id;
      final profileFuture = _deps.profileRepository.getProfile();
      final progressFuture = _fetchProgressOrNull();
      final results = await Future.wait<Object?>([
        profileFuture,
        progressFuture,
      ]);
      final profile = results[0] as UserProfile?;
      if (profile != null) {
        _profile = profile;
        _progress = results[1] as ProfileProgress?;
        await _persistSessionCache();
        _status = SessionStatus.authenticated;
        notifyListeners();
      }
    } on ApiException catch (error) {
      if (error.isUnauthorized) {
        await _clearSessionState();
        _status = SessionStatus.unauthenticated;
        notifyListeners();
      }
      // Otherwise keep showing cached profile data.
    } catch (_) {
      // Keep cached profile data when the network is unavailable.
    }
  }

  Future<ProfileProgress?> _fetchProgressOrNull() async {
    try {
      return await _deps.profileRepository.getProgress();
    } on ApiException catch (error) {
      if (error.isNotFound) return null;
      rethrow;
    }
  }

  Future<void> _persistSessionCache() async {
    final user = _user;
    if (user == null) return;
    await _deps.cache.writeActiveUser(user);
    final profile = _profile;
    if (profile != null) {
      await _deps.cache.writeProfile(user.id, profile);
    }
    final progress = _progress;
    if (progress != null) {
      await _deps.cache.writeProgress(user.id, progress);
    }
  }

  Future<void> _clearSessionState() async {
    final userId = _user?.id;
    await _deps.tokenStorage.clearToken();
    await _deps.cache.clearSession(userId);
    _user = null;
    _profile = null;
    _progress = null;
    _selectedDay = null;
  }

  Future<void> loginWithPassword({
    required String identifier,
    required String password,
  }) async {
    final trimmed = identifier.trim();
    final isEmail = trimmed.contains('@');
    final session = isEmail
        ? await _deps.authRepository.login(
            email: trimmed.toLowerCase(),
            password: password,
          )
        : await _deps.authRepository.login(
            phoneE164: normalizeUzPhone(trimmed),
            password: password,
          );
    await _afterAuth(session);
  }

  Future<OtpRequestResult> requestOtp({
    String? phone,
    String? email,
  }) async {
    final trimmedPhone = phone?.trim();
    return _deps.authRepository.requestOtp(
      phoneE164: trimmedPhone == null || trimmedPhone.isEmpty
          ? null
          : normalizeUzPhone(trimmedPhone),
      email: email?.trim().isEmpty ?? true ? null : email!.trim().toLowerCase(),
    );
  }

  Future<void> loginWithOtp({
    String? phone,
    String? email,
    required String code,
    String? fullName,
    String? inviteCode,
  }) async {
    final trimmedPhone = phone?.trim();
    final session = await _deps.authRepository.verifyOtp(
      phoneE164: trimmedPhone == null || trimmedPhone.isEmpty
          ? null
          : normalizeUzPhone(trimmedPhone),
      email: email?.trim().isEmpty ?? true ? null : email!.trim().toLowerCase(),
      code: code.trim(),
      fullName: fullName?.trim().isEmpty ?? true ? null : fullName!.trim(),
      inviteCode: inviteCode?.trim().isEmpty ?? true
          ? null
          : inviteCode!.trim().toUpperCase(),
    );
    await _afterAuth(session);
  }

  Future<void> register({
    String? phone,
    String? email,
    required String password,
    String? fullName,
    String? inviteCode,
  }) async {
    final trimmedPhone = phone?.trim();
    final session = await _deps.authRepository.register(
      phoneE164: trimmedPhone == null || trimmedPhone.isEmpty
          ? null
          : normalizeUzPhone(trimmedPhone),
      email: email?.trim().isEmpty ?? true ? null : email!.trim().toLowerCase(),
      password: password,
      fullName: fullName?.trim().isEmpty ?? true ? null : fullName!.trim(),
      inviteCode: inviteCode?.trim().isEmpty ?? true
          ? null
          : inviteCode!.trim().toUpperCase(),
    );
    await _afterAuth(session);
  }

  Future<PilotStatus> getPilotStatus() => _deps.authRepository.getPilotStatus();

  Future<List<DemoAccount>> getDemoAccounts() =>
      _deps.authRepository.getDemoAccounts();

  Future<WaitlistResult> joinWaitlist({
    required String fullName,
    String? phone,
    String? email,
    String city = 'Urganch',
  }) {
    final trimmedPhone = phone?.trim();
    return _deps.authRepository.joinWaitlist(
      fullName: fullName.trim(),
      phoneE164: trimmedPhone == null || trimmedPhone.isEmpty
          ? null
          : normalizeUzPhone(trimmedPhone),
      email: email?.trim().isEmpty ?? true ? null : email!.trim().toLowerCase(),
      city: city,
    );
  }

  Future<void> _afterAuth(AuthTokenResponse session) async {
    await _deps.tokenStorage.writeToken(session.accessToken);
    final readBack = await _deps.tokenStorage.readToken();
    authLog(
      'persist keys=[access_token] '
      'tokenIsSet=${readBack != null && readBack.isNotEmpty} '
      'tokenLength=${readBack?.length ?? 0}',
    );
    _user = session.user;
    _deps.store.activeUserId = session.user.id;
    await _deps.cache.writeActiveUser(session.user);
    try {
      await _loadAuthenticatedState();
    } on ApiException catch (error) {
      if (error.isUnauthorized) {
        await _clearSessionState();
        _status = SessionStatus.unauthenticated;
        notifyListeners();
        rethrow;
      }
      await _enterAuthenticatedWithRefresh();
      authLog(
        'post_login result=degraded error=${error.code} '
        'status=${error.statusCode ?? 'n/a'}',
      );
    } catch (error) {
      await _enterAuthenticatedWithRefresh();
      authLog(
        'post_login result=degraded error=${error.runtimeType}',
      );
    }
  }

  Future<void> _enterAuthenticatedWithRefresh() async {
    await _persistSessionCache();
    _status = SessionStatus.authenticated;
    notifyListeners();
    unawaited(_refreshSessionInBackground());
  }

  Future<void> _loadAuthenticatedState() async {
    UserProfile? profile;
    var profileLoadFailed = false;
    try {
      profile = await _deps.profileRepository.getProfile();
      authLog(
        'post_login profile=ok hasProfile=${profile != null}',
      );
    } on ApiException catch (error) {
      if (error.isUnauthorized) rethrow;
      profileLoadFailed = true;
      authLog(
        'post_login profile=error status=${error.statusCode ?? 'n/a'} '
        'error=${error.code}',
      );
    } catch (error) {
      profileLoadFailed = true;
      authLog('post_login profile=error error=${error.runtimeType}');
    }

    if (profile == null && !profileLoadFailed) {
      _profile = null;
      _progress = null;
      _status = SessionStatus.needsProfile;
      authLog('post_login route=needsProfile reason=profileMissing');
      notifyListeners();
      return;
    }

    _profile = profile;
    if (profile != null) {
      try {
        _progress = await _fetchProgressOrNull();
        authLog(
          'post_login progress=ok hasProgress=${_progress != null}',
        );
      } on ApiException catch (error) {
        if (error.isUnauthorized) rethrow;
        _progress = null;
        authLog(
          'post_login progress=error status=${error.statusCode ?? 'n/a'} '
          'error=${error.code}',
        );
      } catch (error) {
        _progress = null;
        authLog('post_login progress=error error=${error.runtimeType}');
      }
    } else {
      _progress = null;
    }

    await _persistSessionCache();
    _status = SessionStatus.authenticated;
    authLog(
      'post_login route=authenticated degradedProfileLoad=$profileLoadFailed',
    );
    notifyListeners();
    if (profileLoadFailed) {
      unawaited(_refreshSessionInBackground());
    }
  }

  Future<void> _refreshProgressInternal() async {
    try {
      _progress = await _deps.profileRepository.getProgress();
    } on ApiException catch (error) {
      if (error.isNotFound) {
        _progress = null;
      } else {
        rethrow;
      }
    }
  }

  Future<void> completeOnboarding(
    ProfileUpsertRequest request, {
    required Map<String, Map<String, dynamic>> onboardingSteps,
    TargetOverrideRequest? targetOverride,
  }) async {
    _profile = await _deps.profileRepository.upsertProfile(request);
    for (final entry in onboardingSteps.entries) {
      await _deps.profileRepository.saveOnboardingStep(
        entry.key,
        entry.value,
      );
    }
    await _deps.profileRepository.completeOnboarding();
    if (targetOverride != null) {
      _profile = await _deps.profileRepository.updateTargets(targetOverride);
    }
    final refreshedProfile = await _deps.profileRepository.getProfile();
    if (refreshedProfile != null) _profile = refreshedProfile;
    final user = _user;
    if (user != null) {
      await _deps.preferencesStorage.writeOnboardingCompleted(user.id, true);
    }
    await _refreshProgressInternal();
    await _persistSessionCache();
    _status = SessionStatus.authenticated;
    notifyListeners();
  }

  Future<void> updateProfile(ProfileUpsertRequest request) async {
    _profile = await _deps.profileRepository.upsertProfile(request);
    await _refreshProgressInternal();
    await _persistSessionCache();
    notifyListeners();
  }

  Future<void> refreshProfileAndProgress() async {
    final profile = await _deps.profileRepository.getProfile();
    if (profile != null) _profile = profile;
    if (profile != null) {
      await _refreshProgressInternal();
      await _persistSessionCache();
      notifyListeners();
    }
  }

  Future<void> refreshProgress() async {
    await _refreshProgressInternal();
    await _persistSessionCache();
    notifyListeners();
  }

  Future<void> logWater(int amountMl, {DateTime? date}) async {
    await _deps.profileRepository.logWater(
      amountMl: amountMl,
      loggedDate: date,
    );
    await _refreshProgressInternal();
    await _persistSessionCache();
    notifyListeners();
  }

  Future<void> logWeight(double weightKg, {String? note}) async {
    await _deps.profileRepository.logWeight(weightKg: weightKg, note: note);
    final profile = await _deps.profileRepository.getProfile();
    if (profile != null) _profile = profile;
    await _refreshProgressInternal();
    await _persistSessionCache();
    notifyListeners();
  }

  Future<void> updateTargets(TargetOverrideRequest request) async {
    _profile = await _deps.profileRepository.updateTargets(request);
    await _persistSessionCache();
    notifyListeners();
  }

  /// Activates Premium via live SUB-01 API when USE_MOCK_API=false, or mock store otherwise.
  Future<void> activateMockPremium() async {
    final current = _user;
    if (current == null) return;
    if (!_deps.config.useMockApi) {
      await _deps.subscriptionRepository.upgradeToPremium();
      _user = await _deps.authRepository.me();
      notifyListeners();
      return;
    }
    final updated = current.copyWith(
      subscriptionTier: SubscriptionTier.premium,
    );
    _deps.store.users[updated.id] = updated;
    _user = updated;
    notifyListeners();
  }

  Future<void> cancelMockPremium() async {
    final current = _user;
    if (current == null) return;
    if (!_deps.config.useMockApi) {
      await _deps.subscriptionRepository.cancelPremium(immediate: true);
      _user = await _deps.authRepository.me();
      notifyListeners();
      return;
    }
    final updated = current.copyWith(subscriptionTier: SubscriptionTier.free);
    _deps.store.users[updated.id] = updated;
    _user = updated;
    notifyListeners();
  }

  Future<void> logout() async {
    try {
      await _deps.authRepository.logout();
    } catch (_) {
      // Local session must still be cleared if network logout fails.
    }
    await _clearSessionState();
    _status = SessionStatus.unauthenticated;
    notifyListeners();
  }

  int? get selectedDay => _selectedDay;
  void setSelectedDay(int? value) {
    _selectedDay = value;
    notifyListeners();
  }

  static String normalizeUzPhone(String raw) {
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.startsWith('998') && digits.length == 12) {
      return '+$digits';
    }
    if (digits.length == 9) return '+998$digits';
    if (raw.trim().startsWith('+998')) return raw.trim();
    return raw.trim();
  }

  static bool isValidUzPhone(String raw) {
    final normalized = normalizeUzPhone(raw);
    return RegExp(r'^\+998\d{9}$').hasMatch(normalized);
  }
}
