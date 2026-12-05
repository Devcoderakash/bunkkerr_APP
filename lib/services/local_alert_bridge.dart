import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Native Android bridge for Snapchat-style heads-up pop-up notifications with
/// Bunkkerrs' signature double-pop chime (`R.raw.bunkkerrs_chime`).
class LocalAlertBridge {
  const LocalAlertBridge._();

  static const MethodChannel _channel = MethodChannel(
    'com.bunkkerrs.app/notifications',
  );

  static bool _permissionGranted = false;

  static Future<bool> initAndRequestPermission() async {
    if (kIsWeb) return false;
    try {
      final granted = await _channel.invokeMethod<bool>(
        'initAndRequestPermission',
      );
      _permissionGranted = granted ?? false;
      return _permissionGranted;
    } catch (_) {
      // Safe no-op on desktop/tests where Android channel is absent.
      return false;
    }
  }

  static Future<void> openNotificationSettings() async {
    if (kIsWeb) return;
    try {
      await _channel.invokeMethod<void>('openNotificationSettings');
    } catch (_) {
      // Safe no-op outside Android.
    }
  }

  static Future<bool> showSystemNotification({
    required String notificationId,
    required String title,
    required String body,
    String subtitle = 'Bunkkerrs',
    String? senderName,
    String? avatarText,
  }) async {
    if (kIsWeb) return false;
    try {
      if (!_permissionGranted) {
        final granted = await initAndRequestPermission();
        if (!granted) return false;
      }
      final numericId = notificationId.hashCode & 0x7fffffff;
      final posted = await _channel.invokeMethod<bool>(
        'showNotification',
        <String, dynamic>{
          'id': numericId,
          'title': title,
          'body': body,
          'subtitle': subtitle,
          'senderName': senderName ?? title,
          'avatarText': avatarText ?? '',
        },
      );
      return posted ?? false;
    } catch (_) {
      return false;
    }
  }
}
