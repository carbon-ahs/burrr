import 'package:burrr/features/home_widget/quick_add_widget_entrypoint.dart'
    as quick_add_widget;
import 'package:flutter/material.dart';

import 'app/app.dart';
import 'core/di/injection.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await configureDependencies();
  runApp(const BurrrApp());
}

/// Entry point used by the Android quick-add widget in a headless engine.
@pragma('vm:entry-point')
Future<void> quickAddWidgetMain() {
  return quick_add_widget.runQuickAddWidgetEntrypoint();
}
