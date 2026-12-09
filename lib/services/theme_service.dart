import 'package:shared_preferences/shared_preferences.dart';

/// Persists user appearance, locale, and prayer preferences locally.
class ThemeService {
  final SharedPreferences _prefs;

  static const _keyDarkMode = 'dark_mode';
  static const _keyLanguage = 'language';
  static const _keyCalcMethod = 'calc_method';
  static const _keyReminders = 'reminders_enabled';
  static const _keyLocation = 'default_location';

  ThemeService(this._prefs);

  Future<bool> isDarkMode() async => _prefs.getBool(_keyDarkMode) ?? false;
  Future<void> setDarkMode(bool value) => _prefs.setBool(_keyDarkMode, value);

  Future<String> getLanguage() async => _prefs.getString(_keyLanguage) ?? 'en';
  Future<void> setLanguage(String code) => _prefs.setString(_keyLanguage, code);

  Future<int> getCalculationMethod() async =>
      _prefs.getInt(_keyCalcMethod) ?? 5;
  Future<void> setCalculationMethod(int method) =>
      _prefs.setInt(_keyCalcMethod, method);

  Future<bool> getRemindersEnabled() async =>
      _prefs.getBool(_keyReminders) ?? false;
  Future<void> setRemindersEnabled(bool value) =>
      _prefs.setBool(_keyReminders, value);

  Future<String> getDefaultLocation() async =>
      _prefs.getString(_keyLocation) ?? 'Cairo, Egypt';
  Future<void> setDefaultLocation(String location) =>
      _prefs.setString(_keyLocation, location);
}
