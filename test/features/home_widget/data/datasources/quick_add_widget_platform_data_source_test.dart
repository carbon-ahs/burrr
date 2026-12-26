import 'package:burrr/core/error/exceptions.dart';
import 'package:burrr/features/home_widget/data/datasources/quick_add_widget_platform_data_source.dart';
import 'package:burrr/features/home_widget/domain/entities/quick_add_request.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group(QuickAddWidgetPlatformDataSource, () {
    const channel = MethodChannel(QuickAddWidgetPlatformDataSource.channelName);
    const dataSource = QuickAddWidgetPlatformDataSource();
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

    tearDown(() {
      messenger.setMockMethodCallHandler(channel, null);
    });

    test('getPendingRequest parses widgetId and amount', () async {
      messenger.setMockMethodCallHandler(channel, (call) async {
        expect(
          call.method,
          QuickAddWidgetPlatformDataSource.getPendingRequestMethod,
        );
        return <String, Object>{'widgetId': 7, 'amount': 1250};
      });

      final request = await dataSource.getPendingRequest();

      expect(request, const QuickAddRequest(widgetId: 7, amount: 1250));
    });

    test('getPendingRequest returns null when no request is pending', () async {
      messenger.setMockMethodCallHandler(channel, (call) async => null);

      final request = await dataSource.getPendingRequest();

      expect(request, isNull);
    });

    test('getPendingRequest rejects malformed payloads', () async {
      messenger.setMockMethodCallHandler(
        channel,
        (call) async => <String, Object>{'widgetId': 'seven', 'amount': 1250},
      );

      await expectLater(
        dataSource.getPendingRequest(),
        throwsA(isA<WidgetBridgeException>()),
      );
    });

    test(
      'getPendingRequest maps platform errors to bridge exceptions',
      () async {
        messenger.setMockMethodCallHandler(channel, (call) async {
          throw PlatformException(code: 'ERR', message: 'bridge unavailable');
        });

        await expectLater(
          dataSource.getPendingRequest(),
          throwsA(
            isA<WidgetBridgeException>().having(
              (error) => error.message,
              'message',
              'bridge unavailable',
            ),
          ),
        );
      },
    );

    test('completeSave sends the success flag', () async {
      MethodCall? received;
      messenger.setMockMethodCallHandler(channel, (call) async {
        received = call;
        return null;
      });

      await dataSource.completeSave(success: true);

      expect(
        received?.method,
        QuickAddWidgetPlatformDataSource.completeSaveMethod,
      );
      expect(received?.arguments, <String, Object>{'success': true});
    });

    test('completeSave maps platform errors to bridge exceptions', () async {
      messenger.setMockMethodCallHandler(channel, (call) async {
        throw PlatformException(code: 'ERR', message: 'failed');
      });

      await expectLater(
        dataSource.completeSave(success: false),
        throwsA(isA<WidgetBridgeException>()),
      );
    });
  });
}
