import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mosquefinder_app/core/service_locator.dart';
import 'package:mosquefinder_app/core/state/app_settings.dart';
import 'package:mosquefinder_app/domain/entities/user_session.dart';
import 'package:mosquefinder_app/services/theme_service.dart';
import 'package:mosquefinder_app/services/user_session_service.dart';
import 'package:mosquefinder_app/ui/screens/onboarding/onboarding_screen.dart';
import 'package:mosquefinder_app/ui/shared/constants.dart';
import 'package:mosquefinder_app/ui/shared/widgets/app_info_dialogs.dart';
import 'package:mosquefinder_app/ui/shared/widgets/settings_tiles.dart';

/// Application settings screen for appearance, language, prayer method, and account state.
class SettingsScreen extends StatefulWidget {
  final ThemeService? themeService;
  final UserSessionService? sessionService;

  const SettingsScreen({super.key, this.themeService, this.sessionService});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const List<String> _egyptLocations = [
    'Cairo, Egypt',
    'Alexandria, Egypt',
    'Giza, Egypt',
    'Luxor, Egypt',
    'Aswan, Egypt',
    'Hurghada, Egypt',
    'Sharm El-Sheikh, Egypt',
    'Port Said, Egypt',
    'Mansoura, Egypt',
    'Tanta, Egypt',
  ];

  late final ThemeService _themeService;
  late final UserSessionService _sessionService;

  bool _darkMode = false;
  String _selectedLanguage = 'English';
  String _selectedCalcMethod = 'Egyptian General Authority';
  bool _remindersEnabled = false;
  String _defaultLocation = 'Cairo, Egypt';
  UserSession _userSession = UserSession.guest();
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _initServices();
  }

  Future<void> _initServices() async {
    final prefs = await SharedPreferences.getInstance();
    _themeService = widget.themeService ?? ThemeService(prefs);
    _sessionService = widget.sessionService ?? UserSessionService(prefs);
    await _loadSettings();
  }

  Future<void> _loadSettings() async {
    final dark = await _themeService.isDarkMode();
    final lang = await _themeService.getLanguage();
    final method = await _themeService.getCalculationMethod();
    final reminders = await _themeService.getRemindersEnabled();
    final location = await _themeService.getDefaultLocation();
    final session = await _sessionService.getSession();

    if (!mounted) return;
    setState(() {
      _darkMode = dark;
      _selectedLanguage = lang == 'ar' ? 'العربية' : 'English';
      _selectedCalcMethod = method == 5
          ? 'Egyptian General Authority'
          : method == 3
          ? 'Muslim World League'
          : 'Umm al-Qura';
      _remindersEnabled = reminders;
      _defaultLocation = location;
      _userSession = session;
      _initialized = true;
    });
  }

  Future<void> _toggleDarkMode(bool value) async {
    final appSettings = context.appSettings;
    await _themeService.setDarkMode(value);
    if (!mounted) return;
    setState(() => _darkMode = value);
    await appSettings?.setDarkMode(value);
  }

  Future<void> _changeLanguage(String lang) async {
    final appSettings = context.appSettings;
    final code = lang == 'العربية' ? 'ar' : 'en';
    await _themeService.setLanguage(code);
    if (!mounted) return;
    setState(() => _selectedLanguage = lang);
    await appSettings?.setLocale(code);
  }

  Future<void> _changeCalcMethod(String method) async {
    final code = method == 'Egyptian General Authority'
        ? 5
        : method == 'Muslim World League'
        ? 3
        : 4;
    await _themeService.setCalculationMethod(code);
    if (mounted) setState(() => _selectedCalcMethod = method);
  }

  Future<void> _toggleReminders(bool value) async {
    await _themeService.setRemindersEnabled(value);
    if (!mounted) return;
    setState(() => _remindersEnabled = value);
    if (value) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Prayer time reminders enabled'),
          backgroundColor: AppConstants.primary,
        ),
      );
    }
  }

  Future<void> _showLocationPicker() async {
    final selected = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Select Default Location'),
        children: _egyptLocations
            .map(
              (loc) => SimpleDialogOption(
                onPressed: () => Navigator.pop(ctx, loc),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Icon(
                        Icons.location_on,
                        size: 18,
                        color: loc == _defaultLocation
                            ? AppConstants.primary
                            : AppConstants.textSecondary,
                      ),
                      const SizedBox(width: 8),
                      Text(loc),
                    ],
                  ),
                ),
              ),
            )
            .toList(),
      ),
    );
    if (selected == null) return;
    await _themeService.setDefaultLocation(selected);
    if (mounted) setState(() => _defaultLocation = selected);
  }

  Future<void> _handleSignOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign Out'),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    await _sessionService.clearSession();
    await ServiceLocator.getViewModel().switchUser(null);
    if (!mounted) return;

    setState(() => _userSession = UserSession.guest());
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Signed out successfully'),
        backgroundColor: AppConstants.primary,
      ),
    );
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const OnboardingScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_initialized) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final secondaryColor = isDark
        ? AppConstants.darkTextSecondary
        : AppConstants.textSecondary;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          const SettingsSectionHeader(title: 'Appearance'),
          _buildSwitchTile(
            icon: Icons.dark_mode,
            title: 'Dark Mode',
            subtitle: 'Use dark theme throughout the app',
            value: _darkMode,
            onChanged: _toggleDarkMode,
          ),
          _buildPickerTile(
            icon: Icons.language,
            title: 'Language',
            subtitle: _selectedLanguage,
            items: const ['English', 'العربية'],
            selected: _selectedLanguage,
            onChanged: _changeLanguage,
          ),
          const SizedBox(height: 8),
          const SettingsSectionHeader(title: 'Prayer Times'),
          _buildPickerTile(
            icon: Icons.calculate,
            title: 'Calculation Method',
            subtitle: _selectedCalcMethod,
            items: const [
              'Egyptian General Authority',
              'Muslim World League',
              'Umm al-Qura',
            ],
            selected: _selectedCalcMethod,
            onChanged: _changeCalcMethod,
          ),
          _buildSwitchTile(
            icon: Icons.notifications_active,
            title: 'Prayer Time Reminders',
            subtitle: 'Get notified before each prayer',
            value: _remindersEnabled,
            onChanged: _toggleReminders,
          ),
          const SizedBox(height: 8),
          const SettingsSectionHeader(title: 'Location'),
          SettingsActionTile(
            icon: Icons.location_on,
            title: 'Default Location',
            subtitle: _defaultLocation,
            onTap: _showLocationPicker,
          ),
          const SettingsActionTile(
            icon: Icons.map,
            title: 'Map Provider',
            subtitle: 'OpenStreetMap (open data)',
          ),
          const SizedBox(height: 8),
          const SettingsSectionHeader(title: 'About'),
          SettingsActionTile(
            icon: Icons.info_outline,
            title: 'About Mosque Finder',
            subtitle: 'Version 1.0.0',
            onTap: () => AppInfoDialogs.showAbout(context),
          ),
          SettingsActionTile(
            icon: Icons.privacy_tip_outlined,
            title: 'Privacy Policy',
            subtitle: 'Your data stays on your device',
            onTap: () => AppInfoDialogs.showPrivacy(context),
          ),
          SettingsActionTile(
            icon: Icons.source,
            title: 'Data Sources & Attribution',
            subtitle: 'OpenStreetMap, AlAdhan API',
            onTap: () => AppInfoDialogs.showDataSources(context),
          ),
          if (_userSession.isLoggedIn) ...[
            const SizedBox(height: 8),
            const SettingsSectionHeader(title: 'Account'),
            SettingsActionTile(
              icon: Icons.person_outline,
              title: _userSession.name,
              subtitle: _userSession.email.isNotEmpty
                  ? _userSession.email
                  : 'Signed in',
            ),
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: const Text(
                'Sign Out',
                style: TextStyle(
                  fontWeight: FontWeight.w500,
                  color: Colors.red,
                ),
              ),
              subtitle: const Text(
                'Clear your session',
                style: TextStyle(fontSize: 12),
              ),
              onTap: _handleSignOut,
            ),
          ],
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'Mosque Finder uses OpenStreetMap data and the AlAdhan API for prayer times. '
              'All calculations use the Egyptian General Authority of Survey method.',
              style: TextStyle(fontSize: 11, color: secondaryColor),
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildSwitchTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return SwitchListTile(
      secondary: Icon(icon, color: AppConstants.primary),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
      value: value,
      onChanged: onChanged,
      activeThumbColor: AppConstants.primary,
    );
  }

  Widget _buildPickerTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required List<String> items,
    required String selected,
    required void Function(String) onChanged,
  }) {
    return SettingsActionTile(
      icon: icon,
      title: title,
      subtitle: subtitle,
      onTap: () {
        showModalBottomSheet(
          context: context,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          builder: (ctx) => SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppConstants.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
                const Divider(height: 1),
                ...items.map((item) {
                  final isSelected = item == selected;
                  return ListTile(
                    leading: isSelected
                        ? const Icon(Icons.check, color: AppConstants.primary)
                        : const SizedBox(width: 24),
                    title: Text(item),
                    selected: isSelected,
                    selectedTileColor: AppConstants.primary.withValues(
                      alpha: 0.05,
                    ),
                    onTap: () {
                      onChanged(item);
                      Navigator.pop(ctx);
                    },
                  );
                }),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );
  }
}
