import 'dart:async';

import 'package:burrr/app/router/app_router.dart';
import 'package:burrr/app/theme/app_theme.dart';
import 'package:burrr/core/constants/app_strings.dart';
import 'package:burrr/core/di/injection.dart';
import 'package:burrr/features/settings/presentation/bloc/theme_cubit.dart';
import 'package:burrr/features/settings/presentation/bloc/theme_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class BurrrApp extends StatelessWidget {
  const BurrrApp({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ThemeCubit>(
      create: (_) {
        final themeCubit = getIt<ThemeCubit>();
        unawaited(themeCubit.loadTheme());
        return themeCubit;
      },
      child: BlocBuilder<ThemeCubit, ThemeState>(
        builder: (context, state) {
          return MaterialApp.router(
            title: AppStrings.appName,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: state.isDark ? ThemeMode.dark : ThemeMode.light,
            routerConfig: appRouter,
          );
        },
      ),
    );
  }
}
