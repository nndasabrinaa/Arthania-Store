class AppUser {
  const AppUser({
    required this.id,
    required this.fullName,
    required this.email,
    this.role = 'customer',
  });

  final String id;
  final String fullName;
  final String email;
  final String role;

  bool get isAdmin => role.toLowerCase() == 'admin';

  factory AppUser.fromProfileMap(Map<String, dynamic> map) {
    return AppUser(
      id: (map['id'] ?? '').toString(),
      fullName: (map['full_name'] ?? '').toString(),
      email: (map['email'] ?? '').toString(),
      role: (map['role'] ?? 'customer').toString(),
    );
  }
}
