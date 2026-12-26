import 'package:burrr/core/error/exceptions.dart';
import 'package:burrr/features/home_widget/domain/entities/quick_add_request.dart';
import 'package:flutter/services.dart';

/// Talks to the Android quick-add widget through a method channel.
class QuickAddWidgetPlatformDataSource {
  const QuickAddWidgetPlatformDataSource({
    MethodChannel channel = const MethodChannel(channelName),
  }) : _channel = channel;

  static const String channelName = 'burrr/quick_add_widget';
  static const String getPendingRequestMethod = 'getPendingRequest';
  static const String completeSaveMethod = 'completeSave';

  final MethodChannel _channel;

  Future<QuickAddRequest?> getPendingRequest() async {
    try {
      final result = await _channel.invokeMethod<Object?>(
        getPendingRequestMethod,
      );
      if (result == null) {
        return null;
      }
      if (result is! Map<Object?, Object?>) {
        throw const WidgetBridgeException(
          'Unexpected quick-add widget request payload',
        );
      }
      final widgetId = result['widgetId'];
      final amount = result['amount'];
      if (widgetId is! int || amount is! int) {
        throw const WidgetBridgeException(
          'Quick-add widget request is missing widgetId or amount',
        );
      }
      return QuickAddRequest(widgetId: widgetId, amount: amount);
    } on PlatformException catch (error) {
      throw WidgetBridgeException(error.message ?? error.code);
    } on MissingPluginException catch (error) {
      throw WidgetBridgeException(
        error.message ?? 'Quick-add widget bridge is unavailable',
      );
    }
  }

  Future<void> completeSave({required bool success}) async {
    try {
      await _channel.invokeMethod<void>(completeSaveMethod, {
        'success': success,
      });
    } on PlatformException catch (error) {
      throw WidgetBridgeException(error.message ?? error.code);
    } on MissingPluginException catch (error) {
      throw WidgetBridgeException(
        error.message ?? 'Quick-add widget bridge is unavailable',
      );
    }
  }
}
