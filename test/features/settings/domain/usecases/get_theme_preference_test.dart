import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/settings/domain/entities/app_theme_preference.dart';
import 'package:burrr/features/settings/domain/repositories/theme_repository.dart';
import 'package:burrr/features/settings/domain/usecases/get_theme_preference.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockThemeRepository extends Mock implements ThemeRepository {}

void main() {
  group(GetThemePreference, () {
    late _MockThemeRepository repository;

    setUp(() {
      repository = _MockThemeRepository();
    });

    test('returns the preference from the repository', () async {
      when(() => repository.getThemePreference()).thenAnswer(
        (_) async =>
            const Right<Failure, AppThemePreference>(AppThemePreference.dark),
      );

      final result = await GetThemePreference(repository)();

      expect(
        result,
        const Right<Failure, AppThemePreference>(AppThemePreference.dark),
      );
      verify(() => repository.getThemePreference()).called(1);
    });

    test('returns the repository failure unchanged', () async {
      const failure = UnexpectedFailure('unavailable');
      when(() => repository.getThemePreference()).thenAnswer(
        (_) async => const Left<Failure, AppThemePreference>(failure),
      );

      final result = await GetThemePreference(repository)();

      expect(result, const Left<Failure, AppThemePreference>(failure));
    });
  });
}
