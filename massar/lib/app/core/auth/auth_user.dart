// auth_user.dart
class AuthUser {
  final int id;
  final String name;
  final String email;
  final String? provider;
  final String? profileImage;

  AuthUser({
    required this.id,
    required this.name,
    required this.email,
    this.provider,
    this.profileImage,
  });

  factory AuthUser.fromJson(Map<String, dynamic> json) => AuthUser(
        id: json['id'],
        name: json['name'] ?? '',
        email: json['email'] ?? '',
        provider: json['provider'],
        profileImage: json['profile_image'],
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'provider': provider,
        'profile_image': profileImage,
      };
}
