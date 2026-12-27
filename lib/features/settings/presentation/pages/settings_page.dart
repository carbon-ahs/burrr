import 'dart:async';

import 'package:burrr/core/di/injection.dart';
import 'package:burrr/features/settings/presentation/bloc/default_entry_kind_cubit.dart';
import 'package:burrr/features/settings/presentation/bloc/theme_cubit.dart';
import 'package:burrr/features/settings/presentation/views/settings_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Provides the app-wide [ThemeCubit] and the [DefaultEntryKindCubit] to
/// [SettingsView].
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<ThemeCubit>.value(value: context.read<ThemeCubit>()),
        BlocProvider<DefaultEntryKindCubit>(
          create: (_) {
            final cubit = getIt<DefaultEntryKindCubit>();
            unawaited(cubit.loadDefaultKind());
            return cubit;
          },
        ),
      ],
      child: const SettingsView(),
    );
  }
}
