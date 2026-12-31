import 'package:android_id/android_id.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';

class DeviceInfoUtils {
  DeviceInfoUtils._();

  // SINGLETON INSTANCE
  static final DeviceInfoUtils instance = DeviceInfoUtils._();

  static final DeviceInfoPlugin _deviceInfo = DeviceInfoPlugin();

  // ============================================================
  // GET MOBILE INFORMATION
  // ============================================================

  Future<String> getMobileInfo() async {
    try {
      final info = await _deviceInfo.deviceInfo;

      if (info is AndroidDeviceInfo) {
        return '${info.manufacturer} ${info.model}';
      }

      if (info is IosDeviceInfo) {
        return 'Apple ${info.utsname.machine}';
      }
    } catch (e, stackTrace) {
      debugPrint('GET MOBILE INFO ERROR: $e\n$stackTrace');
    }

    return '';
  }

  // ============================================================
  // GET DEVICE IDENTIFIER (MAC ADDRESS ALTERNATIVE)
  // ============================================================

  Future<String> getMacAddress() async {
    try {
      final info = await _deviceInfo.deviceInfo;

      if (info is AndroidDeviceInfo) {
        const androidIdPlugin = AndroidId();

        return await androidIdPlugin.getId() ?? '';
      }

      if (info is IosDeviceInfo) {
        return info.identifierForVendor ?? '';
      }
    } catch (e, stackTrace) {
      debugPrint('GET DEVICE IDENTIFIER ERROR: $e\n$stackTrace');
    }

    return '';
  }

  // ============================================================
  // GET MOBILE INFO + MAC ADDRESS
  // ============================================================

  Future<Map<String, String>> getDeviceInfo() async {
    final mobileInfo = await getMobileInfo();
    final macAddress = await getMacAddress();

    return {
      'mobileInfo': mobileInfo,
      'macAddress': macAddress,
    };
  }
}
