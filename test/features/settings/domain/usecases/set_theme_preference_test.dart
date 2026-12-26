import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/settings/domain/entities/app_theme_preference.dart';
import 'package:burrr/features/settings/domain/repositories/theme_repository.dart';
import 'package:burrr/features/settings/domain/usecases/set_theme_preference.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockThemeRepository extends Mock implements ThemeRepository {}

void main() {
  group(SetThemePreference, () {
    late _MockThemeRepository repository;

    setUp(() {
      repository = _MockThemeRepository();
    });

    test('forwards the preference to the repository', () async {
      when(
        () => repository.setThemePreference(AppThemePreference.dark),
      ).thenAnswer((_) async => const Right<Failure, Unit>(unit));

      final result = await SetThemePreference(repository)(
        AppThemePreference.dark,
      );

      expect(result, const Right<Failure, Unit>(unit));
      verify(
        () => repository.setThemePreference(AppThemePreference.dark),
      ).called(1);
    });

    test('returns the repository failure unchanged', () async {
      const failure = UnexpectedFailure('storage full');
      when(
        () => repository.setThemePreference(AppThemePreference.light),
      ).thenAnswer((_) async => const Left<Failure, Unit>(failure));

      final result = await SetThemePreference(repository)(
        AppThemePreference.light,
      );

      expect(result, const Left<Failure, Unit>(failure));
    });
  });
}
