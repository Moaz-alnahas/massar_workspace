// auth_user.dart
class AuthUser {
  final int id;
  final String name;
  final String? email;
  final String? phone;
  final String? provider;
  final String? profileImage;

  AuthUser({
    required this.id,
    required this.name,
    this.email,
    this.phone,
    this.provider,
    this.profileImage,
  });

  /// Phone sign-ups get a stand-in name ("user_9639...") until the person
  /// picks a real one.
  bool get hasPlaceholderName => name.startsWith('user_');

  factory AuthUser.fromJson(Map<String, dynamic> json) => AuthUser(
        id: json['id'],
        name: json['name'] ?? '',
        email: json['email'],
        phone: json['phone'],
        provider: json['provider'],
        profileImage: json['profile_image'],
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'phone': phone,
        'provider': provider,
        'profile_image': profileImage,
      };
}
