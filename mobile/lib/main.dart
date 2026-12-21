import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'app/app_dependencies.dart';
import 'app/intro_launch_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final dependencies = await AppDependencies.create();
  final prefs = await SharedPreferences.getInstance();
  final hasSeenIntro = prefs.getBool(kIntroSeenPrefKey) ?? false;
  runApp(NutriAiApp(
    dependencies: dependencies,
    showIntro: !hasSeenIntro,
  ));
}
