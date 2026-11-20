import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gizilens/core/services/notification_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('dexterous.com/flutter/local_notifications');
  final calls = <MethodCall>[];
  var permissionGranted = true;

  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    permissionGranted = true;
    calls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return (call.method == 'requestPermissions' ||
              call.method == 'requestNotificationsPermission')
          ? permissionGranted
          : true;
    });
  });

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('iOS startup initializes notifications without a permission prompt',
      () async {
    await NotificationService.init();
    expect(calls.map((call) => call.method), ['initialize']);
    final settings = calls.single.arguments as Map;
    expect(settings['requestAlertPermission'], false);
    expect(settings['requestBadgePermission'], false);
    expect(settings['requestSoundPermission'], false);
  });

  test('iOS requests permission before showing a notification', () async {
    await NotificationService.showNotification(
        id: 1, title: 'Gizi', body: 'Ringkasan');
    expect(calls.map((call) => call.method), ['requestPermissions', 'show']);
  });

  test('denied iOS notification permission is handled without throwing',
      () async {
    permissionGranted = false;
    await NotificationService.showNotification(
        id: 1, title: 'Gizi', body: 'Ringkasan');
    expect(calls.map((call) => call.method), ['requestPermissions']);
  });
}
