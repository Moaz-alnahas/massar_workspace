// otp_challenge.dart

/// "A code was sent to [phone] and is valid for [expiresIn] seconds."
class OtpChallenge {
  final String phone;
  final int expiresIn;

  const OtpChallenge({required this.phone, required this.expiresIn});

  factory OtpChallenge.fromJson(Map<String, dynamic> json) => OtpChallenge(
        phone: json['phone'] ?? '',
        expiresIn: json['expires_in'] ?? 60,
      );
}
