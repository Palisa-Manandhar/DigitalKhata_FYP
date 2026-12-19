import 'package:shared_preferences/shared_preferences.dart';

abstract final class AppPreferences {
  static const _key = 'onboardingSeen';
  static Future<bool> get seen async =>
      (await SharedPreferences.getInstance()).getBool(_key) ?? false;
  static Future<bool> complete() async =>
      (await SharedPreferences.getInstance()).setBool(_key, true);
  static Future<bool> resetOnboarding() async =>
      (await SharedPreferences.getInstance()).remove(_key);
}
