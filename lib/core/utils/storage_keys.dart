// Shared helpers for deterministic local storage keys.

/// Converts an email address into a safe SharedPreferences key segment.
String sanitizeEmailKey(String email) =>
    email.trim().toLowerCase().replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '_');
