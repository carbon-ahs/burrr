import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/settings/data/datasources/theme_local_data_source.dart';
import 'package:burrr/features/settings/data/repositories/theme_repository_impl.dart';
import 'package:burrr/features/settings/domain/entities/app_theme_preference.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockThemeLocalDataSource extends Mock implements ThemeLocalDataSource {}

void main() {
  group(ThemeRepositoryImpl, () {
    late _MockThemeLocalDataSource localDataSource;

    setUp(() {
      localDataSource = _MockThemeLocalDataSource();
    });

    test('returns the stored theme preference', () async {
      when(
        () => localDataSource.readThemePreference(),
      ).thenReturn(AppThemePreference.dark);

      final result = await ThemeRepositoryImpl(
        localDataSource,
      ).getThemePreference();

      expect(
        result,
        const Right<Failure, AppThemePreference>(AppThemePreference.dark),
      );
    });

    test('maps unexpected read errors to UnexpectedFailure', () async {
      when(
        () => localDataSource.readThemePreference(),
      ).thenThrow(StateError('oops'));

      final result = await ThemeRepositoryImpl(
        localDataSource,
      ).getThemePreference();

      expect(
        result,
        isA<Left<Failure, AppThemePreference>>().having(
          (left) => left.value,
          'failure',
          isA<UnexpectedFailure>(),
        ),
      );
    });

    test('writes the preference and returns unit', () async {
      when(
        () => localDataSource.writeThemePreference(AppThemePreference.dark),
      ).thenAnswer((_) async {});

      final result = await ThemeRepositoryImpl(
        localDataSource,
      ).setThemePreference(AppThemePreference.dark);

      expect(result, const Right<Failure, Unit>(unit));
      verify(
        () => localDataSource.writeThemePreference(AppThemePreference.dark),
      ).called(1);
    });

    test('maps unexpected write errors to UnexpectedFailure', () async {
      when(
        () => localDataSource.writeThemePreference(AppThemePreference.light),
      ).thenThrow(StateError('oops'));

      final result = await ThemeRepositoryImpl(
        localDataSource,
      ).setThemePreference(AppThemePreference.light);

      expect(
        result,
        isA<Left<Failure, Unit>>().having(
          (left) => left.value,
          'failure',
          isA<UnexpectedFailure>(),
        ),
      );
    });
  });
}
