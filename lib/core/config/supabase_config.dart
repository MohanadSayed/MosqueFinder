import 'package:flutter/foundation.dart' show kIsWeb;

/// Supabase connection configuration.
///
/// Provide values via `--dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...`
/// or update the defaults below.
class SupabaseConfig {
  static const String _rawUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://ohozbjmiiejmlndilqze.supabase.co',
  );

  static String normalizeUrl(String raw) {
    final trimmed = raw.trim().replaceAll(RegExp(r'/+$'), '');
    if (trimmed.endsWith('/rest/v1')) {
      return trimmed.substring(0, trimmed.length - '/rest/v1'.length);
    }
    return trimmed;
  }

  static String get url => normalizeUrl(_rawUrl);

  static const String anonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_V1Y7FUBJccu3XikkS0XMzA_PU2ClMWL',
  );

  /// Deep link used by Supabase password-recovery emails on mobile.
  static String get resetPasswordRedirectUrl =>
      kIsWeb ? Uri.base.origin : 'mosquefinder://reset-password';

  static bool get isConfigured =>
      url.isNotEmpty && anonKey.trim().isNotEmpty;
}
