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
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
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

  test('Android startup initializes notifications', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    await NotificationService.init();
    expect(calls.map((call) => call.method), ['initialize']);
  });

  test('Android requests notification permission before showing', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    await NotificationService.showNotification(
        id: 1, title: 'Gizi', body: 'Ringkasan');
    expect(calls.map((call) => call.method),
        ['requestNotificationsPermission', 'show']);
  });

  test('denied Android notification permission is handled without throwing',
      () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    permissionGranted = false;
    await NotificationService.showNotification(
        id: 1, title: 'Gizi', body: 'Ringkasan');
    expect(
        calls.map((call) => call.method), ['requestNotificationsPermission']);
  });
}
