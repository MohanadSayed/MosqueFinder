import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mosquefinder_app/core/config/supabase_config.dart';
import 'package:mosquefinder_app/core/service_locator.dart';
import 'package:mosquefinder_app/core/theme/app_theme.dart';
import 'package:mosquefinder_app/services/mosque_service.dart';
import 'package:mosquefinder_app/services/user_session_service.dart';
import 'package:mosquefinder_app/services/theme_service.dart';
import 'package:mosquefinder_app/data/repositories/favorites_repository_impl.dart';
import 'package:mosquefinder_app/ui/features/mosque_discovery/view_models/mosque_view_model.dart';
import 'package:mosquefinder_app/ui/screens/auth/reset_password_screen.dart';
import 'package:mosquefinder_app/ui/screens/splash/splash_screen.dart';
import 'package:mosquefinder_app/l10n/app_localizations.dart';

final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();
final GlobalKey<ScaffoldMessengerState> rootScaffoldMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

/// Global notifier so any screen can trigger app-level theme/locale changes
/// without needing to bubble callbacks up through the widget tree.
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

  Future<void> setDarkMode(bool value) async {
    await _themeService.setDarkMode(value);
    _isDarkMode = value;
    notifyListeners();
  }

  Future<void> setLocale(String langCode) async {
    await _themeService.setLanguage(langCode);
    _locale = Locale(langCode);
    notifyListeners();
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (SupabaseConfig.isConfigured) {
    try {
      await Supabase.initialize(
        url: SupabaseConfig.url,
        publishableKey: SupabaseConfig.anonKey,
      );
    } catch (_) {
      // Allow app to launch cleanly using local cache if init fails
    }
  }
  final prefs = await SharedPreferences.getInstance();
  runApp(MosqueFinderApp(prefs: prefs));
}

class MosqueFinderApp extends StatefulWidget {
  final SharedPreferences prefs;
  const MosqueFinderApp({super.key, required this.prefs});

  @override
  State<MosqueFinderApp> createState() => _MosqueFinderAppState();
}

class _MosqueFinderAppState extends State<MosqueFinderApp> {
  late final ThemeService _themeService;
  late final UserSessionService _sessionService;
  late final MosqueService _mosqueService;
  late final MosqueViewModel _viewModel;
  late AppSettings _appSettings;
  StreamSubscription<AuthState>? _authSubscription;

  bool _initialized = false;
  bool _pendingPasswordRecovery = false;

  @override
  void initState() {
    super.initState();
    _initServices();
  }

  Future<void> _initServices() async {
    _themeService = ThemeService(widget.prefs);
    _sessionService = UserSessionService(widget.prefs);
    _mosqueService = MosqueService(Dio());

    _listenToPasswordRecovery();

    final darkMode = await _themeService.isDarkMode();
    final langCode = await _themeService.getLanguage();
    final session = await _sessionService.getSession();

    _viewModel = MosqueViewModel(
      _mosqueService,
      FavoritesRepositoryImpl(widget.prefs, session.isLoggedIn ? session.email : null),
    );
    ServiceLocator.setViewModel(_viewModel);
    // Initialize mosques in background; map renders immediately
    _viewModel.init();

    _appSettings = AppSettings(
      isDarkMode: darkMode,
      locale: Locale(langCode),
      themeService: _themeService,
      sessionService: _sessionService,
    );
    _appSettings.addListener(_onSettingsChanged);

    if (mounted) {
      setState(() => _initialized = true);
    }
  }

  void _listenToPasswordRecovery() {
    if (!SupabaseConfig.isConfigured) return;
    try {
      _authSubscription = Supabase.instance.client.auth.onAuthStateChange.listen(
        (data) {
          if (data.event == AuthChangeEvent.passwordRecovery) {
            _openResetPasswordScreen();
          }
        },
        onError: (Object error, StackTrace _) {
          final msg = error is AuthException
              ? error.message
              : 'Password reset link is invalid or expired. Please request a new one.';
          WidgetsBinding.instance.addPostFrameCallback((_) {
            rootScaffoldMessengerKey.currentState
              ?..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(
                  content: Text(msg),
                  backgroundColor: Colors.red.shade700,
                  duration: const Duration(seconds: 5),
                ),
              );
          });
        },
      );
    } catch (_) {
      // Supabase not initialized (e.g. unit/widget tests)
    }
  }

  void _openResetPasswordScreen() {
    _pendingPasswordRecovery = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || ResetPasswordScreen.isActive) return;
      final nav = rootNavigatorKey.currentState;
      if (nav != null) {
        nav.pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (_) => ResetPasswordScreen(
              isSessionReady: true,
              sessionService: _sessionService,
            ),
          ),
          (_) => false,
        );
      }
    });
  }

  void _onSettingsChanged() {
    // Rebuild MaterialApp when theme or locale changes
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    _appSettings.removeListener(_onSettingsChanged);
    _appSettings.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_initialized) {
      return const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Center(child: CircularProgressIndicator()),
      );
    }

    return _AppSettingsInheritedWidget(
      settings: _appSettings,
      child: MaterialApp(
        navigatorKey: rootNavigatorKey,
        scaffoldMessengerKey: rootScaffoldMessengerKey,
        title: 'Mosque Finder',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode:
            _appSettings.isDarkMode ? ThemeMode.dark : ThemeMode.light,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('en'), Locale('ar')],
        locale: _appSettings.locale,
        home: _pendingPasswordRecovery
            ? ResetPasswordScreen(
                isSessionReady: true,
                sessionService: _sessionService,
              )
            : const SplashScreen(),
      ),
    );
  }
}

/// InheritedWidget to propagate AppSettings to any subtree widget
class _AppSettingsInheritedWidget extends InheritedWidget {
  final AppSettings settings;

  const _AppSettingsInheritedWidget({
    required this.settings,
    required super.child,
  });

  static AppSettings? of(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<_AppSettingsInheritedWidget>()
        ?.settings;
  }

  @override
  bool updateShouldNotify(_AppSettingsInheritedWidget old) =>
      settings != old.settings;
}

/// Extension to access AppSettings from any BuildContext
extension AppSettingsContext on BuildContext {
  AppSettings? get appSettings =>
      _AppSettingsInheritedWidget.of(this);
}
