enum UserRole {
  b2c('b2c'),
  kitchen('kitchen'),
  dietitian('dietitian'),
  b2b('b2b'),
  admin('admin');

  const UserRole(this.wire);
  final String wire;

  static UserRole fromWire(String? value) {
    return UserRole.values.firstWhere(
      (item) => item.wire == value,
      orElse: () => UserRole.b2c,
    );
  }
}

enum SubscriptionTier {
  free('free'),
  premium('premium');

  const SubscriptionTier(this.wire);
  final String wire;

  static SubscriptionTier fromWire(String? value) {
    return SubscriptionTier.values.firstWhere(
      (item) => item.wire == value,
      orElse: () => SubscriptionTier.free,
    );
  }
}

class AppUser {
  const AppUser({
    required this.id,
    required this.phoneE164,
    required this.email,
    required this.fullName,
    required this.role,
    required this.subscriptionTier,
    required this.isActive,
    required this.inviteCodeUsed,
    required this.createdAt,
  });

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: (json['id'] as num).toInt(),
      phoneE164: json['phone_e164'] as String?,
      email: json['email'] as String?,
      fullName: json['full_name'] as String?,
      role: UserRole.fromWire(json['role'] as String?),
      subscriptionTier:
          SubscriptionTier.fromWire(json['subscription_tier'] as String?),
      isActive: json['is_active'] as bool? ?? true,
      inviteCodeUsed: json['invite_code_used'] as String?,
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  final int id;
  final String? phoneE164;
  final String? email;
  final String? fullName;
  final UserRole role;
  final SubscriptionTier subscriptionTier;
  final bool isActive;
  final String? inviteCodeUsed;
  final DateTime createdAt;

  String get displayName {
    final name = fullName?.trim();
    if (name != null && name.isNotEmpty) return name;
    if (email != null && email!.isNotEmpty) return email!.split('@').first;
    return phoneE164 ?? 'Foydalanuvchi';
  }

  bool get isPremium => subscriptionTier == SubscriptionTier.premium;

  Map<String, dynamic> toJson() => {
        'id': id,
        'phone_e164': phoneE164,
        'email': email,
        'full_name': fullName,
        'role': role.wire,
        'subscription_tier': subscriptionTier.wire,
        'is_active': isActive,
        'invite_code_used': inviteCodeUsed,
        'created_at': createdAt.toIso8601String(),
      };

  AppUser copyWith({
    SubscriptionTier? subscriptionTier,
    String? fullName,
    String? phoneE164,
    String? email,
  }) {
    return AppUser(
      id: id,
      phoneE164: phoneE164 ?? this.phoneE164,
      email: email ?? this.email,
      fullName: fullName ?? this.fullName,
      role: role,
      subscriptionTier: subscriptionTier ?? this.subscriptionTier,
      isActive: isActive,
      inviteCodeUsed: inviteCodeUsed,
      createdAt: createdAt,
    );
  }
}

class AuthTokenResponse {
  const AuthTokenResponse({
    required this.accessToken,
    required this.tokenType,
    required this.expiresAt,
    required this.isNewUser,
    required this.user,
  });

  factory AuthTokenResponse.fromJson(Map<String, dynamic> json) {
    return AuthTokenResponse(
      accessToken: json['access_token'] as String,
      tokenType: json['token_type'] as String? ?? 'bearer',
      expiresAt: DateTime.tryParse(json['expires_at'] as String? ?? '') ??
          DateTime.now().add(const Duration(days: 1)),
      isNewUser: json['is_new_user'] as bool? ?? false,
      user: AppUser.fromJson(json['user'] as Map<String, dynamic>),
    );
  }

  final String accessToken;
  final String tokenType;
  final DateTime expiresAt;
  final bool isNewUser;
  final AppUser user;
}

class DemoAccount {
  const DemoAccount({
    required this.email,
    required this.phoneE164,
    required this.fullName,
    required this.role,
    required this.subscriptionTier,
    required this.password,
  });

  factory DemoAccount.fromJson(Map<String, dynamic> json) {
    return DemoAccount(
      email: json['email'] as String?,
      phoneE164: json['phone_e164'] as String?,
      fullName: json['full_name'] as String?,
      role: UserRole.fromWire(json['role'] as String?),
      subscriptionTier:
          SubscriptionTier.fromWire(json['subscription_tier'] as String?),
      password: json['password'] as String? ?? '',
    );
  }

  final String? email;
  final String? phoneE164;
  final String? fullName;
  final UserRole role;
  final SubscriptionTier subscriptionTier;
  final String password;

  String get identifier => (email?.trim().isNotEmpty ?? false)
      ? email!.trim()
      : (phoneE164 ?? '');
}

class PilotStatus {
  const PilotStatus({
    required this.pilotInviteOnly,
    required this.defaultCity,
  });

  factory PilotStatus.fromJson(Map<String, dynamic> json) {
    return PilotStatus(
      pilotInviteOnly: json['pilot_invite_only'] as bool? ?? false,
      defaultCity: json['default_city'] as String? ?? 'Urganch',
    );
  }

  final bool pilotInviteOnly;
  final String defaultCity;
}

class OtpRequestResult {
  const OtpRequestResult({
    required this.provider,
    required this.identifier,
    required this.channel,
    required this.expiresInSeconds,
    this.devCode,
  });

  factory OtpRequestResult.fromJson(Map<String, dynamic> json) {
    return OtpRequestResult(
      provider: json['provider'] as String? ?? '',
      identifier: json['identifier'] as String? ?? '',
      channel: json['channel'] as String? ?? '',
      expiresInSeconds: (json['expires_in_seconds'] as num?)?.toInt() ?? 60,
      devCode: json['dev_code'] as String?,
    );
  }

  final String provider;
  final String identifier;
  final String channel;
  final int expiresInSeconds;
  final String? devCode;
}

class WaitlistResult {
  const WaitlistResult({
    required this.id,
    required this.city,
    required this.status,
  });

  factory WaitlistResult.fromJson(Map<String, dynamic> json) {
    return WaitlistResult(
      id: (json['id'] as num).toInt(),
      city: json['city'] as String? ?? '',
      status: json['status'] as String? ?? 'waiting',
    );
  }

  final int id;
  final String city;
  final String status;
}
