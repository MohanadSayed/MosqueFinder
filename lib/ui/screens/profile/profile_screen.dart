import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:geolocator/geolocator.dart';
import 'package:mosquefinder_app/core/utils/avatar_picker.dart';
import 'package:mosquefinder_app/ui/shared/constants.dart';
import 'package:mosquefinder_app/ui/shared/widgets/user_avatar.dart';
import 'package:mosquefinder_app/ui/screens/auth/login_screen.dart';
import 'package:mosquefinder_app/services/user_session_service.dart';
import 'package:mosquefinder_app/services/theme_service.dart';
import 'package:mosquefinder_app/domain/entities/user_session.dart';
import 'package:mosquefinder_app/core/service_locator.dart';
import 'package:mosquefinder_app/ui/screens/settings/settings_screen.dart';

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
  late UserSessionService _sessionService;
  late ThemeService _themeService;

  @override
  void initState() {
    super.initState();
    _initAll();
  }

  // Single combined init to avoid late-initialization race condition
  Future<void> _initAll() async {
    final prefs = await SharedPreferences.getInstance();
    _sessionService = widget.sessionService ?? UserSessionService(prefs);
    _themeService = ThemeService(prefs);

    final session = await _sessionService.getSession();
    final reminders = await _themeService.getRemindersEnabled();

    // Check location permission without prompting
    LocationPermission permission = LocationPermission.denied;
    try {
      permission = await Geolocator.checkPermission();
    } catch (_) {}

    if (mounted) {
      setState(() {
        _userSession = session;
        _remindersEnabled = reminders;
        _locationGranted = permission == LocationPermission.whileInUse ||
            permission == LocationPermission.always;
        _isInitialized = true;
      });
    }
  }

  Future<void> _loadSession() async {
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
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile photo updated!'),
            backgroundColor: AppConstants.primary,
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Failed to update profile photo'),
            backgroundColor: Colors.red.shade700,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isUpdatingProfile = false);
    }
  }

  Future<void> _editProfileName() async {
    if (!_userSession.isLoggedIn || _isUpdatingProfile) return;
    final controller = TextEditingController(text: _userSession.name);
    final newName = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Name'),
        content: TextField(
          controller: controller,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'Full Name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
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

    if (confirmed == true) {
      await _sessionService.clearSession();
      await ServiceLocator.getViewModel().switchUser(null);
      if (mounted) {
        setState(() => _userSession = UserSession.guest());
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Signed out successfully'),
            backgroundColor: AppConstants.primary,
          ),
        );
      }
    }
  }

  Future<void> _toggleReminders(bool value) async {
    await _themeService.setRemindersEnabled(value);
    setState(() => _remindersEnabled = value);
    if (mounted && value) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Prayer time reminders enabled'),
          backgroundColor: AppConstants.primary,
        ),
      );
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
      setState(() {
        _locationGranted = result == LocationPermission.whileInUse ||
            result == LocationPermission.always;
      });
      if (mounted && _locationGranted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Location permission granted'),
            backgroundColor: AppConstants.primary,
          ),
        );
      }
    } else if (permission == LocationPermission.deniedForever) {
      if (mounted) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Location Permission'),
            content: Text(
              kIsWeb
                  ? 'Location permission is blocked in your browser. Please allow Location from the browser site settings.'
                  : 'Location permission was permanently denied. '
                      'Please enable it from App Settings.',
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
    } else {
      // Already granted — do nothing, just update toggle state
      setState(() {
        _locationGranted = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_isInitialized) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        children: [
          // Profile header
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppConstants.primary,
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(24),
              ),
            ),
            child: Column(
              children: [
                // Avatar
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

                // Name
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
                          child: Icon(
                            Icons.edit,
                            color: Colors.white70,
                            size: 16,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),

                if (_userSession.isLoggedIn) ...[
                  const SizedBox(height: 4),
                  Text(
                    _userSession.email,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                    ),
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
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                        ),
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

                // Sign In / Change Account button
                ElevatedButton(
                  onPressed: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            LoginScreen(sessionService: _sessionService),
                      ),
                    );
                    await _loadSession();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppConstants.primary,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32,
                      vertical: 12,
                    ),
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
          ),

          const SizedBox(height: 16),

          // Preferences
          _buildSectionTitle(context, 'Preferences'),
          // Location Services (real permission check)
          ListTile(
            leading: Icon(
              Icons.location_on,
              color: _locationGranted
                  ? AppConstants.primary
                  : AppConstants.textSecondary,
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
            secondary:
                const Icon(Icons.notifications_none, color: AppConstants.primary),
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

          // Settings
          _buildSectionTitle(context, 'App'),
          ListTile(
            leading:
                const Icon(Icons.settings_outlined, color: AppConstants.primary),
            title: const Text(
              'Settings',
              style: TextStyle(fontWeight: FontWeight.w500),
            ),
            subtitle: const Text(
              'Theme, language, prayer calculation',
              style: TextStyle(fontSize: 12),
            ),
            trailing: const Icon(
              Icons.chevron_right,
              color: AppConstants.textSecondary,
            ),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),

          // About
          _buildSectionTitle(context, 'About'),
          _buildTile(
            context,
            icon: Icons.info_outline,
            title: 'About Mosque Finder',
            subtitle: 'Version 1.0.0',
            onTap: () => _showAboutDialog(context),
          ),
          _buildTile(
            context,
            icon: Icons.privacy_tip_outlined,
            title: 'Privacy Policy',
            subtitle: 'How we handle your data',
            onTap: () => _showPrivacyDialog(context),
          ),

          // Logout (only when logged in)
          if (_userSession.isLoggedIn) ...[
            const SizedBox(height: 8),
            _buildSectionTitle(context, 'Account'),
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
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'Data: OpenStreetMap contributors • AlAdhan API\n'
              'Prayer times: Egyptian General Authority of Survey method',
              style: TextStyle(
                fontSize: 11,
                color: AppConstants.textSecondary,
              ),
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: AppConstants.textSecondary,
          letterSpacing: 0.8,
        ),
      ),
    );
  }

  Widget _buildTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: AppConstants.primary),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
      trailing: trailing ??
          const Icon(Icons.chevron_right, color: AppConstants.textSecondary),
      onTap: onTap,
    );
  }

  void _showAboutDialog(BuildContext context) {
    showAboutDialog(
      context: context,
      applicationName: 'Mosque Finder',
      applicationVersion: '1.0.0',
      applicationLegalese: '© 2024 Mosque Finder\nOpenStreetMap contributors',
      children: const [
        SizedBox(height: 8),
        Text(
          'Discover nearby mosques with real-time OpenStreetMap data '
          'and accurate prayer times for Egypt.',
        ),
      ],
    );
  }

  void _showPrivacyDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Privacy Policy'),
        content: const SingleChildScrollView(
          child: Text(
            'Mosque Finder stores all your data locally on your device.\n\n'
            'We do not collect, transmit, or store any personal information '
            'on external servers.\n\n'
            'Your location is used only to find nearby mosques and is never stored.\n\n'
            'Your favorites and preferences remain private and are never shared '
            'with third parties.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
