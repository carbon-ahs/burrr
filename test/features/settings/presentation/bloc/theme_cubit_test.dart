import 'package:bloc_test/bloc_test.dart';
import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/settings/domain/entities/app_theme_preference.dart';
import 'package:burrr/features/settings/domain/usecases/get_theme_preference.dart';
import 'package:burrr/features/settings/domain/usecases/set_theme_preference.dart';
import 'package:burrr/features/settings/presentation/bloc/theme_cubit.dart';
import 'package:burrr/features/settings/presentation/bloc/theme_state.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockGetThemePreference extends Mock implements GetThemePreference {}

class _MockSetThemePreference extends Mock implements SetThemePreference {}

void main() {
  group(ThemeCubit, () {
    late _MockGetThemePreference getThemePreference;
    late _MockSetThemePreference setThemePreference;

    setUp(() {
      getThemePreference = _MockGetThemePreference();
      setThemePreference = _MockSetThemePreference();
    });

    ThemeCubit buildCubit() => ThemeCubit(
      getThemePreference: getThemePreference,
      setThemePreference: setThemePreference,
    );

    group('loadTheme', () {
      blocTest<ThemeCubit, ThemeState>(
        'emits ready with the saved dark preference',
        setUp: () {
          when(() => getThemePreference()).thenAnswer(
            (_) async => const Right<Failure, AppThemePreference>(
              AppThemePreference.dark,
            ),
          );
        },
        build: buildCubit,
        act: (cubit) => cubit.loadTheme(),
        expect: () => [
          const ThemeState(
            status: ThemeStatus.ready,
            preference: AppThemePreference.dark,
          ),
        ],
        verify: (_) {
          verify(() => getThemePreference()).called(1);
        },
      );

      blocTest<ThemeCubit, ThemeState>(
        'emits ready with light when no preference is saved',
        setUp: () {
          when(() => getThemePreference()).thenAnswer(
            (_) async => const Right<Failure, AppThemePreference>(
              AppThemePreference.light,
            ),
          );
        },
        build: buildCubit,
        act: (cubit) => cubit.loadTheme(),
        expect: () => [const ThemeState(status: ThemeStatus.ready)],
      );

      blocTest<ThemeCubit, ThemeState>(
        'emits failure when loading fails',
        setUp: () {
          const failure = UnexpectedFailure('storage unavailable');
          when(() => getThemePreference()).thenAnswer(
            (_) async => const Left<Failure, AppThemePreference>(failure),
          );
        },
        build: buildCubit,
        act: (cubit) => cubit.loadTheme(),
        expect: () => [
          const ThemeState(
            status: ThemeStatus.failure,
            failure: UnexpectedFailure('storage unavailable'),
          ),
        ],
        errors: () => [isA<UnexpectedFailure>()],
      );
    });

    group('setDarkMode', () {
      blocTest<ThemeCubit, ThemeState>(
        'saves dark and emits ready with dark preference',
        setUp: () {
          when(
            () => setThemePreference(AppThemePreference.dark),
          ).thenAnswer((_) async => const Right<Failure, Unit>(unit));
        },
        build: buildCubit,
        act: (cubit) => cubit.setDarkMode(isDark: true),
        expect: () => [
          const ThemeState(
            status: ThemeStatus.ready,
            preference: AppThemePreference.dark,
          ),
        ],
        verify: (_) {
          verify(() => setThemePreference(AppThemePreference.dark)).called(1);
        },
      );

      blocTest<ThemeCubit, ThemeState>(
        'saves light and emits ready with light preference',
        setUp: () {
          when(
            () => setThemePreference(AppThemePreference.light),
          ).thenAnswer((_) async => const Right<Failure, Unit>(unit));
        },
        build: buildCubit,
        act: (cubit) => cubit.setDarkMode(isDark: false),
        expect: () => [const ThemeState(status: ThemeStatus.ready)],
        verify: (_) {
          verify(() => setThemePreference(AppThemePreference.light)).called(1);
        },
      );

      blocTest<ThemeCubit, ThemeState>(
        'emits failure and keeps the current preference when saving fails',
        setUp: () {
          const failure = UnexpectedFailure('storage full');
          when(
            () => setThemePreference(AppThemePreference.dark),
          ).thenAnswer((_) async => const Left<Failure, Unit>(failure));
        },
        build: buildCubit,
        act: (cubit) => cubit.setDarkMode(isDark: true),
        expect: () => [
          const ThemeState(
            status: ThemeStatus.failure,
            failure: UnexpectedFailure('storage full'),
          ),
        ],
        errors: () => [isA<UnexpectedFailure>()],
      );
    });
  });
}
