import 'package:flutter/material.dart';

import '../core/constants/app_strings.dart';
import 'router/app_router.dart';

class BurrrApp extends StatelessWidget {
  const BurrrApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: AppStrings.appName,
      debugShowCheckedModeBanner: false,
      routerConfig: appRouter,
    );
  }
}
