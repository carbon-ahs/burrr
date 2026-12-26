import 'package:burrr/core/error/exceptions.dart';
import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/home_widget/data/datasources/quick_add_widget_platform_data_source.dart';
import 'package:burrr/features/home_widget/data/repositories/quick_add_widget_repository_impl.dart';
import 'package:burrr/features/home_widget/domain/entities/quick_add_request.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockQuickAddWidgetPlatformDataSource extends Mock
    implements QuickAddWidgetPlatformDataSource {}

void main() {
  group(QuickAddWidgetRepositoryImpl, () {
    const request = QuickAddRequest(widgetId: 3, amount: 500);
    late _MockQuickAddWidgetPlatformDataSource dataSource;
    late QuickAddWidgetRepositoryImpl repository;

    setUp(() {
      dataSource = _MockQuickAddWidgetPlatformDataSource();
      repository = QuickAddWidgetRepositoryImpl(dataSource);
    });

    test(
      'getPendingRequest returns the request from the data source',
      () async {
        when(
          () => dataSource.getPendingRequest(),
        ).thenAnswer((_) async => request);

        final result = await repository.getPendingRequest();

        expect(result, const Right<Failure, QuickAddRequest?>(request));
      },
    );

    test('getPendingRequest maps WidgetBridgeException to failure', () async {
      when(
        () => dataSource.getPendingRequest(),
      ).thenThrow(const WidgetBridgeException('bridge down'));

      final result = await repository.getPendingRequest();

      expect(
        result,
        const Left<Failure, QuickAddRequest?>(UnexpectedFailure('bridge down')),
      );
    });

    test('completeSave returns Right(unit) on success', () async {
      when(
        () => dataSource.completeSave(success: true),
      ).thenAnswer((_) async {});

      final result = await repository.completeSave(success: true);

      expect(result, const Right<Failure, Unit>(unit));
      verify(() => dataSource.completeSave(success: true)).called(1);
    });

    test('completeSave maps WidgetBridgeException to failure', () async {
      when(
        () => dataSource.completeSave(success: false),
      ).thenThrow(const WidgetBridgeException('gone'));

      final result = await repository.completeSave(success: false);

      expect(result, const Left<Failure, Unit>(UnexpectedFailure('gone')));
    });
  });
}
