import 'package:flutter/material.dart';
import 'package:mosquefinder_app/services/theme_service.dart';
import 'package:mosquefinder_app/services/user_session_service.dart';

/// Global app settings notifier controlling theme mode and active locale.
class AppSettings extends ChangeNotifier {
  bool _isDarkMode;
  Locale _locale;
  final ThemeService _themeService;
  final UserSessionService sessionService;

  AppSettings({
    required bool isDarkMode,
    required Locale locale,
    required ThemeService themeService,
    required this.sessionService,
  }) : _isDarkMode = isDarkMode,
       _locale = locale,
       _themeService = themeService;

  bool get isDarkMode => _isDarkMode;
  Locale get locale => _locale;

  /// Persists and broadcasts dark mode changes across the widget tree.
  Future<void> setDarkMode(bool value) async {
    await _themeService.setDarkMode(value);
    _isDarkMode = value;
    notifyListeners();
  }

  /// Persists and broadcasts locale (`en` / `ar`) changes.
  Future<void> setLocale(String langCode) async {
    await _themeService.setLanguage(langCode);
    _locale = Locale(langCode);
    notifyListeners();
  }
}

/// Exposes [AppSettings] to descendant widgets without external DI packages.
class AppSettingsProvider extends InheritedWidget {
  final AppSettings settings;

  const AppSettingsProvider({
    super.key,
    required this.settings,
    required super.child,
  });

  static AppSettings? of(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<AppSettingsProvider>()
        ?.settings;
  }

  @override
  bool updateShouldNotify(AppSettingsProvider oldWidget) =>
      settings != oldWidget.settings;
}

/// Convenience accessor for reading [AppSettings] from any [BuildContext].
extension AppSettingsContext on BuildContext {
  AppSettings? get appSettings => AppSettingsProvider.of(this);
}
