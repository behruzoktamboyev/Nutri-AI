import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../scaling/app_scale_tokens.dart';
import '../theme/app_colors.dart';

/// Shared profile avatar used by Home and Kundalik.
///
/// It always reads the signed-in user from [AppScope], so the initial and
/// Premium state cannot diverge between screens.
class ProfileAvatarBadge extends StatelessWidget {
  const ProfileAvatarBadge({
    super.key,
    this.size = 36,
    this.onTap,
  });

  final double size;
  final VoidCallback? onTap;

  static String initialFor(String? name) {
    final trimmed = (name ?? '').trim();
    if (trimmed.isEmpty) return 'D';
    return String.fromCharCode(trimmed.runes.first).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final user = AppScope.of(context).session.user;
    final sc = context.sc;
    final scaledSize = sc.s(size, min: 30, max: 46);
    final initial = initialFor(user?.displayName);
    final isPremium = user?.isPremium ?? false;
    final ringWidth = sc.stroke((scaledSize * 0.075).clamp(2.0, 3.2));

    final avatar = Container(
      width: scaledSize,
      height: scaledSize,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: context.colors.primaryContainer,
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          initial,
          style: TextStyle(
            fontSize: scaledSize * 0.36,
            fontWeight: FontWeight.w700,
            color: context.colors.primary,
            height: 1.2,
          ),
        ),
      ),
    );

    final decoratedAvatar = isPremium
        ? Container(
            padding: EdgeInsets.all(ringWidth),
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFF59E0B), Color(0xFFFBBF24)],
              ),
            ),
            child: avatar,
          )
        : avatar;

    final hitSize = sc.tap(scaledSize);
    final badgeSize = sc.s(scaledSize * 0.44, min: 15, max: 21);

    final content = SizedBox(
      width: hitSize,
      height: hitSize,
      child: Center(
        child: SizedBox(
          width: scaledSize,
          height: scaledSize,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              decoratedAvatar,
              if (isPremium)
                Positioned(
                  right: -2,
                  bottom: -2,
                  child: Container(
                    width: badgeSize,
                    height: badgeSize,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFFF59E0B),
                      border: Border.all(
                        color: Colors.white,
                        width: sc.stroke(1.8),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.16),
                          blurRadius: 4,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.workspace_premium_rounded,
                      size: badgeSize * 0.68,
                      color: Colors.white,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );

    if (onTap == null) {
      return Semantics(
        image: true,
        label: isPremium ? 'Premium avatar' : 'Profil avatar',
        child: content,
      );
    }

    return Semantics(
      button: true,
      label: isPremium ? 'Premium profil avatar' : 'Profil avatar',
      child: InkResponse(
        onTap: onTap,
        radius: hitSize / 2,
        customBorder: const CircleBorder(),
        child: content,
      ),
    );
  }
}
