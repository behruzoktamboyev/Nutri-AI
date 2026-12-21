import 'package:flutter/material.dart';

import '../core/l10n/l10n_ext.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_theme.dart';
import '../core/widgets/nutri_widgets.dart';
import '../features/auth/models/auth_models.dart';
import '../features/auth/presentation/welcome_screen.dart';
import '../features/marketplace/presentation/cart_controller.dart';
import '../features/profile/presentation/onboarding_screen.dart';
import '../l10n/generated/app_localizations.dart';
import 'app_dependencies.dart';
import 'app_scope.dart';
import 'b2c_shell.dart';
import 'intro_launch_screen.dart';
import 'session_controller.dart';

class NutriAiApp extends StatefulWidget {
  const NutriAiApp({
    super.key,
    required this.dependencies,
    this.showIntro = false,
  });

  final AppDependencies dependencies;
  final bool showIntro;

  @override
  State<NutriAiApp> createState() => _NutriAiAppState();
}

class _NutriAiAppState extends State<NutriAiApp> {
  late final SessionController _session;
  final CartController _cart = CartController();

  @override
  void initState() {
    super.initState();
    _session = SessionController(widget.dependencies);
    _session.initialize();
  }

  @override
  void dispose() {
    _cart.dispose();
    _session.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      dependencies: widget.dependencies,
      session: _session,
      cart: _cart,
      child: AnimatedBuilder(
        animation: _session,
        builder: (context, _) => MaterialApp(
          title: 'Nutri AI',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: _session.themeMode,
          locale: _session.locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: widget.showIntro
              ? IntroLaunchScreen(
                  nextScreenBuilder: (_) => const AuthGate(),
                )
              : const AuthGate(),
        ),
      ),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final session = AppScope.of(context).session;
    return switch (session.status) {
      SessionStatus.initializing => const Scaffold(
          backgroundColor: Color(0xFF000000),
          body: Center(child: CircularProgressIndicator()),
        ),
      SessionStatus.unauthenticated => const WelcomeScreen(),
      SessionStatus.needsProfile => const OnboardingScreen(),
      SessionStatus.authenticated => switch (session.user?.role) {
          null || UserRole.b2c => const B2cShell(),
          final role => _RoleUnavailableScreen(role: role),
        },
      SessionStatus.failure => Scaffold(
          body: AppErrorView(
            message: context.l10n.networkError,
            onRetry: session.initialize,
          ),
        ),
    };
  }
}

class _RoleUnavailableScreen extends StatelessWidget {
  const _RoleUnavailableScreen({required this.role});

  final UserRole role;

  String _roleName(AppLocalizations l10n) {
    return switch (role) {
      UserRole.b2c => l10n.roleNameB2c,
      UserRole.kitchen => l10n.roleNameKitchen,
      UserRole.dietitian => l10n.roleNameDietitian,
      UserRole.b2b => l10n.roleNameB2b,
      UserRole.admin => l10n.roleNameAdmin,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final session = AppScope.of(context).session;
    return Scaffold(
      appBar: AppBar(title: const NutriLogo()),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.construction_rounded,
                size: 44,
                color: context.colors.primary,
              ),
              const SizedBox(height: 12),
              Text(
                _roleName(l10n),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 6),
              Text(
                l10n.rolePortalUnavailable,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: session.logout,
                icon: const Icon(Icons.logout_rounded),
                label: Text(l10n.logout),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
