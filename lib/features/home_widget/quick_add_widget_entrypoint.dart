import 'dart:developer';
import 'dart:ui';

import 'package:burrr/core/di/injection.dart';
import 'package:burrr/features/home_widget/data/datasources/quick_add_widget_platform_data_source.dart';
import 'package:burrr/features/home_widget/presentation/quick_add_widget_background_handler.dart';
import 'package:flutter/widgets.dart';

/// Bootstraps a headless background isolate for the Android quick-add widget.
///
/// Reached through the [quickAddWidgetMain] entry point in `lib/main.dart` so
/// the library is always part of the compiled app in debug and release builds.
Future<void> runQuickAddWidgetEntrypoint() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    DartPluginRegistrant.ensureInitialized();
    await configureDependencies();
    await getIt<QuickAddWidgetBackgroundHandler>().handle();
  } catch (error, stackTrace) {
    log(
      'Quick-add widget save failed',
      name: 'quick_add_widget',
      error: error,
      stackTrace: stackTrace,
    );
    try {
      await const QuickAddWidgetPlatformDataSource().completeSave(
        success: false,
      );
    } catch (_) {
      // The widget falls back to its own timeout when the bridge is gone.
    }
  }
}
