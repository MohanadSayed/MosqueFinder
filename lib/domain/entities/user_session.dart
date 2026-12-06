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

  factory UserSession.guest() => const UserSession(
    name: 'Guest User',
    email: '',
    isLoggedIn: false,
  );

  /// Demo/local session (no real auth backend)
  factory UserSession.demo(String name, String email) => UserSession(
    name: name,
    email: email,
    isLoggedIn: true,
    provider: 'Email',
  );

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
