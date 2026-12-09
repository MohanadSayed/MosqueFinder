import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mosquefinder_app/core/service_locator.dart';
import 'package:mosquefinder_app/core/utils/avatar_picker.dart';
import 'package:mosquefinder_app/domain/entities/user_session.dart';
import 'package:mosquefinder_app/services/theme_service.dart';
import 'package:mosquefinder_app/services/user_session_service.dart';
import 'package:mosquefinder_app/ui/screens/auth/login_screen.dart';
import 'package:mosquefinder_app/ui/screens/settings/settings_screen.dart';
import 'package:mosquefinder_app/ui/shared/constants.dart';
import 'package:mosquefinder_app/ui/shared/widgets/app_info_dialogs.dart';
import 'package:mosquefinder_app/ui/shared/widgets/settings_tiles.dart';
import 'package:mosquefinder_app/ui/shared/widgets/user_avatar.dart';

/// User profile hub managing account status, avatar/name edits, permissions, and app settings.
class ProfileScreen extends StatefulWidget {
  final UserSessionService? sessionService;

  const ProfileScreen({super.key, this.sessionService});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  UserSession _userSession = UserSession.guest();
  bool _remindersEnabled = false;
  bool _locationGranted = false;
  bool _isInitialized = false;
  bool _isUpdatingProfile = false;

  late final UserSessionService _sessionService;
  late final ThemeService _themeService;

  @override
  void initState() {
    super.initState();
    _initAll();
  }

  Future<void> _initAll() async {
    final prefs = await SharedPreferences.getInstance();
    _sessionService = widget.sessionService ?? UserSessionService(prefs);
    _themeService = ThemeService(prefs);

    final session = await _sessionService.getSession();
    final reminders = await _themeService.getRemindersEnabled();

    var permission = LocationPermission.denied;
    try {
      permission = await Geolocator.checkPermission();
    } catch (_) {}

    if (!mounted) return;
    setState(() {
      _userSession = session;
      _remindersEnabled = reminders;
      _locationGranted =
          permission == LocationPermission.whileInUse ||
          permission == LocationPermission.always;
      _isInitialized = true;
    });
  }

  Future<void> _reloadSession() async {
    final session = await _sessionService.getSession();
    await ServiceLocator.getViewModel().switchUser(
      session.isLoggedIn ? session.email : null,
    );
    if (mounted) setState(() => _userSession = session);
  }

  Future<void> _changeProfilePhoto() async {
    if (!_userSession.isLoggedIn || _isUpdatingProfile) return;
    final picked = await pickAvatarImage(context);
    if (picked == null || !mounted) return;

    setState(() => _isUpdatingProfile = true);
    try {
      final updated = await _sessionService.updateProfilePhoto(
        picked.bytes,
        extension: picked.extension,
      );
      if (updated != null && mounted) {
        setState(() => _userSession = updated);
        _showSnack('Profile photo updated!', AppConstants.primary);
      }
    } catch (_) {
      if (mounted) {
        _showSnack('Failed to update profile photo', Colors.red.shade700);
      }
    } finally {
      if (mounted) setState(() => _isUpdatingProfile = false);
    }
  }

  Future<void> _editProfileName() async {
    if (!_userSession.isLoggedIn || _isUpdatingProfile) return;

    final newName = await showDialog<String>(
      context: context,
      builder: (_) => _EditNameDialog(initialName: _userSession.name),
    );
    if (newName == null || newName.isEmpty || newName == _userSession.name) {
      return;
    }

    setState(() => _isUpdatingProfile = true);
    try {
      final updated = await _sessionService.updateProfileName(newName);
      if (updated != null && mounted) {
        setState(() => _userSession = updated);
      }
    } finally {
      if (mounted) setState(() => _isUpdatingProfile = false);
    }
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
    _showSnack('Signed out successfully', AppConstants.primary);
  }

  Future<void> _toggleReminders(bool value) async {
    await _themeService.setRemindersEnabled(value);
    if (!mounted) return;
    setState(() => _remindersEnabled = value);
    if (value) {
      _showSnack('Prayer time reminders enabled', AppConstants.primary);
    }
  }

  Future<void> _handleLocationToggle() async {
    final permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied ||
        permission == LocationPermission.unableToDetermine) {
      var result = await Geolocator.requestPermission();
      if (kIsWeb && result == LocationPermission.deniedForever) {
        result = await Geolocator.checkPermission();
      }
      if (!mounted) return;
      final granted =
          result == LocationPermission.whileInUse ||
          result == LocationPermission.always;
      setState(() => _locationGranted = granted);
      if (granted) {
        _showSnack('Location permission granted', AppConstants.primary);
      }
      return;
    }

    if (permission == LocationPermission.deniedForever) {
      if (!mounted) return;
      _showBlockedLocationDialog();
      return;
    }

    setState(() => _locationGranted = true);
  }

  void _showBlockedLocationDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Location Permission'),
        content: Text(
          kIsWeb
              ? 'Location permission is blocked in your browser. Please allow Location from the browser site settings.'
              : 'Location permission was permanently denied. Please enable it from App Settings.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(kIsWeb ? 'OK' : 'Cancel'),
          ),
          if (!kIsWeb)
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                Geolocator.openAppSettings();
              },
              child: const Text('Open Settings'),
            ),
        ],
      ),
    );
  }

  void _showSnack(String message, Color backgroundColor) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: backgroundColor),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_isInitialized) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final secondaryColor = isDark
        ? AppConstants.darkTextSecondary
        : AppConstants.textSecondary;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        children: [
          _buildHeader(),
          const SizedBox(height: 16),
          const SettingsSectionHeader(title: 'Preferences'),
          ListTile(
            leading: Icon(
              Icons.location_on,
              color: _locationGranted ? AppConstants.primary : secondaryColor,
            ),
            title: const Text(
              'Location Services',
              style: TextStyle(fontWeight: FontWeight.w500),
            ),
            subtitle: Text(
              _locationGranted ? 'Enabled' : 'Tap to enable',
              style: const TextStyle(fontSize: 12),
            ),
            trailing: Switch(
              value: _locationGranted,
              onChanged: (_) => _handleLocationToggle(),
              activeThumbColor: AppConstants.primary,
            ),
            onTap: _handleLocationToggle,
          ),
          SwitchListTile(
            secondary: const Icon(
              Icons.notifications_none,
              color: AppConstants.primary,
            ),
            title: const Text(
              'Prayer Time Reminders',
              style: TextStyle(fontWeight: FontWeight.w500),
            ),
            subtitle: const Text(
              'Get notified before each prayer',
              style: TextStyle(fontSize: 12),
            ),
            value: _remindersEnabled,
            onChanged: _toggleReminders,
            activeThumbColor: AppConstants.primary,
          ),
          const SizedBox(height: 8),
          const SettingsSectionHeader(title: 'App'),
          SettingsActionTile(
            icon: Icons.settings_outlined,
            title: 'Settings',
            subtitle: 'Theme, language, prayer calculation',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),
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
            subtitle: 'How we handle your data',
            onTap: () => AppInfoDialogs.showPrivacy(context),
          ),
          if (_userSession.isLoggedIn) ...[
            const SizedBox(height: 8),
            const SettingsSectionHeader(title: 'Account'),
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
              'Data: OpenStreetMap contributors • AlAdhan API\n'
              'Prayer times: Egyptian General Authority of Survey method',
              style: TextStyle(fontSize: 11, color: secondaryColor),
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(
        color: AppConstants.primary,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
      ),
      child: Column(
        children: [
          GestureDetector(
            onTap: _userSession.isLoggedIn ? _changeProfilePhoto : null,
            child: Stack(
              alignment: Alignment.center,
              children: [
                UserAvatar(
                  photoUrl: _userSession.photoUrl,
                  isLoggedIn: _userSession.isLoggedIn,
                  size: 92,
                ),
                if (_isUpdatingProfile)
                  Container(
                    width: 92,
                    height: 92,
                    decoration: const BoxDecoration(
                      color: Colors.black38,
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2.5,
                      ),
                    ),
                  ),
                if (_userSession.isLoggedIn && !_isUpdatingProfile)
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppConstants.primary,
                          width: 1.5,
                        ),
                      ),
                      child: const Icon(
                        Icons.camera_alt,
                        size: 16,
                        color: AppConstants.primary,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _userSession.name,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (_userSession.isLoggedIn) ...[
                const SizedBox(width: 6),
                InkWell(
                  onTap: _editProfileName,
                  borderRadius: BorderRadius.circular(12),
                  child: const Padding(
                    padding: EdgeInsets.all(4),
                    child: Icon(Icons.edit, color: Colors.white70, size: 16),
                  ),
                ),
              ],
            ],
          ),
          if (_userSession.isLoggedIn) ...[
            const SizedBox(height: 4),
            Text(
              _userSession.email,
              style: const TextStyle(color: Colors.white70, fontSize: 14),
            ),
            if (_userSession.provider != null) ...[
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'via ${_userSession.provider}',
                  style: const TextStyle(color: Colors.white70, fontSize: 11),
                ),
              ),
            ],
          ] else ...[
            const SizedBox(height: 4),
            const Text(
              'Sign in to save your favorites',
              style: TextStyle(color: Colors.white70, fontSize: 14),
            ),
          ],
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => LoginScreen(sessionService: _sessionService),
                ),
              );
              await _reloadSession();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: AppConstants.primary,
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(
              _userSession.isLoggedIn ? 'Change Account' : 'Sign In',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _EditNameDialog extends StatefulWidget {
  final String initialName;

  const _EditNameDialog({required this.initialName});

  @override
  State<_EditNameDialog> createState() => _EditNameDialogState();
}

class _EditNameDialogState extends State<_EditNameDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit Name'),
      content: TextField(
        controller: _controller,
        textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(labelText: 'Full Name'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, _controller.text.trim()),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
