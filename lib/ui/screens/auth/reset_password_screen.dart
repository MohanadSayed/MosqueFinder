import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mosquefinder_app/core/config/supabase_config.dart';
import 'package:mosquefinder_app/core/service_locator.dart';
import 'package:mosquefinder_app/services/user_session_service.dart';
import 'package:mosquefinder_app/ui/screens/auth/widgets/auth_widgets.dart';
import 'package:mosquefinder_app/ui/screens/home/app_home.dart';
import 'package:mosquefinder_app/ui/shared/constants.dart';

/// Handles Supabase password recovery via deep link (`mosquefinder://reset-password`)
/// or manual link/OTP entry while waiting for email confirmation.
class ResetPasswordScreen extends StatefulWidget {
  final String? email;
  final bool isSessionReady;
  final UserSessionService? sessionService;

  /// Prevents stacking duplicate recovery screens when incoming auth events fire.
  static bool isActive = false;

  const ResetPasswordScreen({
    super.key,
    this.email,
    this.isSessionReady = false,
    this.sessionService,
  });

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  final _recoveryInputController = TextEditingController();

  late bool _sessionReady;
  bool _isLoading = false;
  bool _showManualEntry = false;
  String? _errorMessage;

  UserSessionService? _sessionService;
  StreamSubscription<AuthState>? _authSub;

  @override
  void initState() {
    super.initState();
    ResetPasswordScreen.isActive = true;
    _sessionReady = widget.isSessionReady;
    _sessionService = widget.sessionService;
    _initSessionAndListener();
  }

  Future<void> _initSessionAndListener() async {
    _sessionService ??= UserSessionService(
      await SharedPreferences.getInstance(),
    );

    final client = SupabaseConfig.clientOrNull;
    if (!_sessionReady && client != null) {
      _authSub = client.auth.onAuthStateChange.listen((data) {
        if (data.event == AuthChangeEvent.passwordRecovery && mounted) {
          setState(() {
            _sessionReady = true;
            _errorMessage = null;
          });
        }
      });
    }
  }

  @override
  void dispose() {
    ResetPasswordScreen.isActive = false;
    _authSub?.cancel();
    _passwordController.dispose();
    _confirmController.dispose();
    _recoveryInputController.dispose();
    super.dispose();
  }

  Future<UserSessionService> _getService() async => _sessionService ??=
      UserSessionService(await SharedPreferences.getInstance());

  Future<void> _verifyManualInput() async {
    final input = _recoveryInputController.text.trim();
    if (input.isEmpty) {
      setState(() {
        _errorMessage =
            'Please paste the browser link or enter the reset code.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final service = await _getService();
    final res = await service.verifyRecoveryInput(
      email: widget.email ?? '',
      input: input,
    );

    if (!mounted) return;
    setState(() {
      _isLoading = false;
      if (res.success) {
        _sessionReady = true;
      } else {
        _errorMessage = res.errorMessage ?? 'Invalid reset link or code.';
      }
    });
  }

  Future<void> _resendEmail() async {
    final email = widget.email?.trim() ?? '';
    if (email.isEmpty) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final service = await _getService();
    final res = await service.resetPassword(email);
    if (!mounted) return;
    setState(() => _isLoading = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          res.success
              ? 'Reset email resent to $email'
              : (res.errorMessage ?? 'Could not resend email'),
        ),
        backgroundColor: res.success
            ? AppConstants.primary
            : Colors.red.shade700,
      ),
    );
  }

  Future<void> _handleUpdatePassword() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final service = await _getService();
    final res = await service.updatePassword(_passwordController.text);
    if (!mounted) return;

    if (!res.success) {
      setState(() {
        _isLoading = false;
        _errorMessage =
            res.errorMessage ?? 'Could not update password. Please try again.';
      });
      return;
    }

    await ServiceLocator.getViewModel().switchUser(res.session?.email);
    if (!mounted) return;
    setState(() => _isLoading = false);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Password updated successfully!'),
        backgroundColor: AppConstants.primary,
      ),
    );

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const AppHome()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    String t(String en, String ar) => isAr ? ar : en;

    return Scaffold(
      appBar: AppBar(
        title: Text(t('Reset Password', 'إعادة تعيين كلمة المرور')),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: _sessionReady
              ? _buildNewPasswordForm(theme, t)
              : _buildWaitingForEmailStep(theme, t),
        ),
      ),
    );
  }

  Widget _buildWaitingForEmailStep(
    ThemeData theme,
    String Function(String, String) t,
  ) {
    final email = widget.email ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 16),
        _buildIconBadge(Icons.mark_email_read_outlined, size: 84, iconSize: 44),
        const SizedBox(height: 20),
        Text(
          t('Check Your Email', 'تحقق من بريدك الإلكتروني'),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          email.isNotEmpty
              ? t(
                  'We sent a password reset link to:\n$email\n\nTap "Reset Password" inside the email to return to Mosque Finder and set your new password.',
                  'تم إرسال رابط إعادة تعيين كلمة المرور إلى:\n$email\n\nاضغط على زر إعادة التعيين داخل الإيميل ليفتح التطبيق مباشرة وتكتب كلمة المرور الجديدة.',
                )
              : t(
                  'Tap the reset link in your email to open Mosque Finder and set a new password.',
                  'اضغط على رابط إعادة التعيين داخل الإيميل لفتح التطبيق وتعيين كلمة المرور الجديدة.',
                ),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14,
            height: 1.5,
            color: theme.colorScheme.onSurface.withValues(alpha: 0.75),
          ),
        ),
        const SizedBox(height: 20),
        if (_errorMessage != null) AuthErrorBanner(message: _errorMessage!),
        if (email.isNotEmpty)
          OutlinedButton.icon(
            onPressed: _isLoading ? null : _resendEmail,
            icon: const Icon(Icons.refresh),
            label: Text(t('Resend Reset Email', 'إعادة إرسال الإيميل')),
          ),
        const SizedBox(height: 12),
        TextButton.icon(
          onPressed: () => setState(() => _showManualEntry = !_showManualEntry),
          icon: Icon(
            _showManualEntry ? Icons.expand_less : Icons.link,
            size: 18,
          ),
          label: Text(
            t(
              "Link didn't open the app? Paste link or code",
              'الرابط لم يفتح التطبيق؟ الصق الرابط أو الكود هنا',
            ),
          ),
        ),
        if (_showManualEntry) _buildManualEntryBox(theme, t),
      ],
    );
  }

  Widget _buildManualEntryBox(
    ThemeData theme,
    String Function(String, String) t,
  ) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.onSurface.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.colorScheme.onSurface.withValues(alpha: 0.12),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            t(
              'Paste the full URL from your browser address bar (contains code=...) or the 6-digit code from the email:',
              'الصق الرابط الذي فتح في المتصفح (يحتوي على code=...) أو الكود المرسل في الإيميل:',
            ),
            style: TextStyle(
              fontSize: 12,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _recoveryInputController,
            decoration: InputDecoration(
              labelText: t('Reset link or code', 'رابط أو كود التعيين'),
              hintText: 'mosquefinder://reset-password?code=...',
              prefixIcon: const Icon(Icons.vpn_key_outlined),
            ),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: _isLoading ? null : _verifyManualInput,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppConstants.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            child: _isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(t('Verify & Continue', 'تحقق ومتابعة')),
          ),
        ],
      ),
    );
  }

  Widget _buildNewPasswordForm(
    ThemeData theme,
    String Function(String, String) t,
  ) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 12),
          _buildIconBadge(Icons.lock_reset, size: 80, iconSize: 42),
          const SizedBox(height: 20),
          Text(
            t('Create New Password', 'إنشاء كلمة مرور جديدة'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            t(
              'Enter a strong new password for your Mosque Finder account.',
              'أدخل كلمة مرور جديدة قوية لحسابك في باحث المساجد.',
            ),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 24),
          if (_errorMessage != null) AuthErrorBanner(message: _errorMessage!),
          PasswordFormField(
            controller: _passwordController,
            labelText: t('New Password', 'كلمة المرور الجديدة'),
            validator: (v) {
              if (v == null || v.length < 6) {
                return t(
                  'Password must be at least 6 characters',
                  'كلمة المرور يجب أن لا تقل عن 6 أحرف',
                );
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          PasswordFormField(
            controller: _confirmController,
            labelText: t('Confirm New Password', 'تأكيد كلمة المرور'),
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _handleUpdatePassword(),
            validator: (v) => v != _passwordController.text
                ? t('Passwords do not match', 'كلمتا المرور غير متطابقتين')
                : null,
          ),
          const SizedBox(height: 28),
          AuthSubmitButton(
            label: t('Update Password', 'تحديث كلمة المرور'),
            isLoading: _isLoading,
            onPressed: _handleUpdatePassword,
          ),
        ],
      ),
    );
  }

  Widget _buildIconBadge(
    IconData icon, {
    required double size,
    required double iconSize,
  }) {
    return Center(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: AppConstants.primary.withValues(alpha: 0.14),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: iconSize, color: AppConstants.primary),
      ),
    );
  }
}
