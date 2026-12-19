import 'package:flutter/widgets.dart';

import '../features/marketplace/presentation/cart_controller.dart';
import 'app_dependencies.dart';
import 'session_controller.dart';

class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.dependencies,
    required this.session,
    required this.cart,
    required super.child,
  });

  final AppDependencies dependencies;
  final SessionController session;
  final CartController cart;

  static AppScope of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope not found in widget tree');
    return scope!;
  }

  static AppScope read(BuildContext context) {
    final element =
        context.getElementForInheritedWidgetOfExactType<AppScope>();
    assert(element != null, 'AppScope not found in widget tree');
    return element!.widget as AppScope;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) {
    return dependencies != oldWidget.dependencies ||
        session != oldWidget.session ||
        cart != oldWidget.cart;
  }
}
