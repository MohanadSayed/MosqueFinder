import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mosquefinder_app/core/config/supabase_config.dart';
import 'package:mosquefinder_app/core/service_locator.dart';
import 'package:mosquefinder_app/core/state/app_settings.dart';
import 'package:mosquefinder_app/core/theme/app_theme.dart';
import 'package:mosquefinder_app/data/repositories/favorites_repository_impl.dart';
import 'package:mosquefinder_app/l10n/app_localizations.dart';
import 'package:mosquefinder_app/services/mosque_service.dart';
import 'package:mosquefinder_app/services/theme_service.dart';
import 'package:mosquefinder_app/services/user_session_service.dart';
import 'package:mosquefinder_app/ui/features/mosque_discovery/view_models/mosque_view_model.dart';
import 'package:mosquefinder_app/ui/screens/auth/reset_password_screen.dart';
import 'package:mosquefinder_app/ui/screens/splash/splash_screen.dart';

export 'package:mosquefinder_app/core/state/app_settings.dart'
    show AppSettings, AppSettingsContext;

final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();
final GlobalKey<ScaffoldMessengerState> rootScaffoldMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Supabase when configured; fall back cleanly to local mode on error
  if (SupabaseConfig.isConfigured) {
    try {
      await Supabase.initialize(
        url: SupabaseConfig.url,
        publishableKey: SupabaseConfig.anonKey,
      );
    } catch (_) {
      // Allow offline/local launch if cloud initialization fails
    }
  }

  final prefs = await SharedPreferences.getInstance();
  runApp(MosqueFinderApp(prefs: prefs));
}

/// Root widget that wires services, localization, theme, and auth deep links.
class MosqueFinderApp extends StatefulWidget {
  final SharedPreferences prefs;

  const MosqueFinderApp({super.key, required this.prefs});

  @override
  State<MosqueFinderApp> createState() => _MosqueFinderAppState();
}

class _MosqueFinderAppState extends State<MosqueFinderApp> {
  late final ThemeService _themeService;
  late final UserSessionService _sessionService;
  MosqueViewModel? _viewModel;
  AppSettings? _appSettings;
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

    _listenToPasswordRecovery();

    final darkMode = await _themeService.isDarkMode();
    final langCode = await _themeService.getLanguage();
    final session = await _sessionService.getSession();

    final viewModel = MosqueViewModel(
      MosqueService(Dio()),
      FavoritesRepositoryImpl(
        widget.prefs,
        session.isLoggedIn ? session.email : null,
      ),
    );
    _viewModel = viewModel;
    ServiceLocator.setViewModel(viewModel);
    // Load initial mosques asynchronously so startup rendering never blocks
    viewModel.init();

    final settings = AppSettings(
      isDarkMode: darkMode,
      locale: Locale(langCode),
      themeService: _themeService,
      sessionService: _sessionService,
    );
    settings.addListener(_onSettingsChanged);
    _appSettings = settings;

    if (mounted) {
      setState(() => _initialized = true);
    }
  }

  void _listenToPasswordRecovery() {
    final client = SupabaseConfig.clientOrNull;
    if (client == null) return;

    _authSubscription = client.auth.onAuthStateChange.listen(
      (data) {
        if (data.event == AuthChangeEvent.passwordRecovery) {
          _openResetPasswordScreen();
        }
      },
      onError: (Object error, StackTrace _) {
        final message = error is AuthException
            ? error.message
            : 'Password reset link is invalid or expired. Please request a new one.';
        WidgetsBinding.instance.addPostFrameCallback((_) {
          rootScaffoldMessengerKey.currentState
            ?..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(message),
                backgroundColor: Colors.red.shade700,
                duration: const Duration(seconds: 5),
              ),
            );
        });
      },
    );
  }

  void _openResetPasswordScreen() {
    _pendingPasswordRecovery = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || ResetPasswordScreen.isActive) return;
      rootNavigatorKey.currentState?.pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => ResetPasswordScreen(
            isSessionReady: true,
            sessionService: _sessionService,
          ),
        ),
        (_) => false,
      );
    });
  }

  void _onSettingsChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    _appSettings?.removeListener(_onSettingsChanged);
    _appSettings?.dispose();
    _viewModel?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = _appSettings;
    if (!_initialized || settings == null) {
      return const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Center(child: CircularProgressIndicator()),
      );
    }

    return AppSettingsProvider(
      settings: settings,
      child: MaterialApp(
        navigatorKey: rootNavigatorKey,
        scaffoldMessengerKey: rootScaffoldMessengerKey,
        title: 'Mosque Finder',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: settings.isDarkMode ? ThemeMode.dark : ThemeMode.light,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('en'), Locale('ar')],
        locale: settings.locale,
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
