import 'package:flutter/widgets.dart';

import 'app_dependencies.dart';
import 'session_controller.dart';

class AppScope extends InheritedNotifier<SessionController> {
  const AppScope({
    super.key,
    required this.dependencies,
    required SessionController session,
    required super.child,
  }) : super(notifier: session);

  final AppDependencies dependencies;

  SessionController get session => notifier!;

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
}
