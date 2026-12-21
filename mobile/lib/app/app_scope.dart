import 'package:flutter/widgets.dart';

import '../core/scaling/app_scale_controller.dart';
import '../features/marketplace/presentation/cart_controller.dart';
import 'app_dependencies.dart';
import 'session_controller.dart';

class AppScope extends InheritedNotifier<Listenable> {
  AppScope({
    super.key,
    required this.dependencies,
    required this.session,
    required this.cart,
    required this.scale,
    required super.child,
  }) : super(notifier: Listenable.merge([session, cart, scale]));

  final AppDependencies dependencies;
  final SessionController session;
  final CartController cart;
  final AppScaleController scale;

  static AppScope of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope not found in widget tree');
    return scope!;
  }

  static AppScope read(BuildContext context) {
    final element = context.getElementForInheritedWidgetOfExactType<AppScope>();
    assert(element != null, 'AppScope not found in widget tree');
    return element!.widget as AppScope;
  }
}
