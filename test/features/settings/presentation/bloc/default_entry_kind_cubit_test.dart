import 'package:bloc_test/bloc_test.dart';
import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/settings/domain/entities/default_entry_kind.dart';
import 'package:burrr/features/settings/domain/usecases/get_default_entry_kind.dart';
import 'package:burrr/features/settings/domain/usecases/set_default_entry_kind.dart';
import 'package:burrr/features/settings/presentation/bloc/default_entry_kind_cubit.dart';
import 'package:burrr/features/settings/presentation/bloc/default_entry_kind_state.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockGetDefaultEntryKind extends Mock implements GetDefaultEntryKind {}

class _MockSetDefaultEntryKind extends Mock implements SetDefaultEntryKind {}

void main() {
  group(DefaultEntryKindCubit, () {
    late _MockGetDefaultEntryKind getDefaultEntryKind;
    late _MockSetDefaultEntryKind setDefaultEntryKind;

    setUp(() {
      getDefaultEntryKind = _MockGetDefaultEntryKind();
      setDefaultEntryKind = _MockSetDefaultEntryKind();
    });

    DefaultEntryKindCubit buildCubit() => DefaultEntryKindCubit(
      getDefaultEntryKind: getDefaultEntryKind,
      setDefaultEntryKind: setDefaultEntryKind,
    );

    group('loadDefaultKind', () {
      blocTest<DefaultEntryKindCubit, DefaultEntryKindState>(
        'emits ready with the saved income preference',
        setUp: () {
          when(() => getDefaultEntryKind()).thenAnswer(
            (_) async =>
                const Right<Failure, DefaultEntryKind>(DefaultEntryKind.income),
          );
        },
        build: buildCubit,
        act: (cubit) => cubit.loadDefaultKind(),
        expect: () => [
          const DefaultEntryKindState(
            status: DefaultEntryKindStatus.ready,
            kind: DefaultEntryKind.income,
          ),
        ],
        verify: (_) {
          verify(() => getDefaultEntryKind()).called(1);
        },
      );

      blocTest<DefaultEntryKindCubit, DefaultEntryKindState>(
        'emits ready with expense when saved as expense',
        setUp: () {
          when(() => getDefaultEntryKind()).thenAnswer(
            (_) async => const Right<Failure, DefaultEntryKind>(
              DefaultEntryKind.expense,
            ),
          );
        },
        build: buildCubit,
        act: (cubit) => cubit.loadDefaultKind(),
        expect: () => [
          const DefaultEntryKindState(status: DefaultEntryKindStatus.ready),
        ],
      );

      blocTest<DefaultEntryKindCubit, DefaultEntryKindState>(
        'emits failure when loading fails',
        setUp: () {
          const failure = UnexpectedFailure('storage unavailable');
          when(() => getDefaultEntryKind()).thenAnswer(
            (_) async => const Left<Failure, DefaultEntryKind>(failure),
          );
        },
        build: buildCubit,
        act: (cubit) => cubit.loadDefaultKind(),
        expect: () => [
          const DefaultEntryKindState(
            status: DefaultEntryKindStatus.failure,
            failure: UnexpectedFailure('storage unavailable'),
          ),
        ],
        errors: () => [isA<UnexpectedFailure>()],
      );
    });

    group('setDefaultKind', () {
      blocTest<DefaultEntryKindCubit, DefaultEntryKindState>(
        'saves income and emits ready with income',
        setUp: () {
          when(
            () => setDefaultEntryKind(DefaultEntryKind.income),
          ).thenAnswer((_) async => const Right<Failure, Unit>(unit));
        },
        build: buildCubit,
        act: (cubit) => cubit.setDefaultKind(DefaultEntryKind.income),
        expect: () => [
          const DefaultEntryKindState(
            status: DefaultEntryKindStatus.ready,
            kind: DefaultEntryKind.income,
          ),
        ],
        verify: (_) {
          verify(() => setDefaultEntryKind(DefaultEntryKind.income)).called(1);
        },
      );

      blocTest<DefaultEntryKindCubit, DefaultEntryKindState>(
        'saves expense and emits ready with expense',
        setUp: () {
          when(
            () => setDefaultEntryKind(DefaultEntryKind.expense),
          ).thenAnswer((_) async => const Right<Failure, Unit>(unit));
        },
        build: buildCubit,
        act: (cubit) => cubit.setDefaultKind(DefaultEntryKind.expense),
        expect: () => [
          const DefaultEntryKindState(status: DefaultEntryKindStatus.ready),
        ],
        verify: (_) {
          verify(() => setDefaultEntryKind(DefaultEntryKind.expense)).called(1);
        },
      );

      blocTest<DefaultEntryKindCubit, DefaultEntryKindState>(
        'emits failure and keeps the current kind when saving fails',
        setUp: () {
          const failure = UnexpectedFailure('storage full');
          when(
            () => setDefaultEntryKind(DefaultEntryKind.income),
          ).thenAnswer((_) async => const Left<Failure, Unit>(failure));
        },
        build: buildCubit,
        act: (cubit) => cubit.setDefaultKind(DefaultEntryKind.income),
        expect: () => [
          const DefaultEntryKindState(
            status: DefaultEntryKindStatus.failure,
            failure: UnexpectedFailure('storage full'),
          ),
        ],
        errors: () => [isA<UnexpectedFailure>()],
      );
    });
  });
}
