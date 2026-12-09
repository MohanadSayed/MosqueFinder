/// Authenticated or guest user profile state.
class UserSession {
  final String? userId;
  final String name;
  final String email;
  final bool isLoggedIn;
  final String? photoUrl;
  final String? provider;

  const UserSession({
    this.userId,
    required this.name,
    required this.email,
    required this.isLoggedIn,
    this.photoUrl,
    this.provider,
  });

  /// Unauthenticated guest session used before login or after sign-out.
  factory UserSession.guest() =>
      const UserSession(name: 'Guest User', email: '', isLoggedIn: false);

  UserSession copyWith({
    String? userId,
    String? name,
    String? email,
    bool? isLoggedIn,
    String? photoUrl,
    bool clearPhotoUrl = false,
    String? provider,
  }) {
    return UserSession(
      userId: userId ?? this.userId,
      name: name ?? this.name,
      email: email ?? this.email,
      isLoggedIn: isLoggedIn ?? this.isLoggedIn,
      photoUrl: clearPhotoUrl ? null : (photoUrl ?? this.photoUrl),
      provider: provider ?? this.provider,
    );
  }
}
