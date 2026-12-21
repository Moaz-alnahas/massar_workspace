// otp_challenge.dart

/// "A code was sent to [phone] and is valid for [expiresIn] seconds."
/// [phone] is the phone number or, for an email sign-up, the email address.
class OtpChallenge {
  final String phone;
  final int expiresIn;

  const OtpChallenge({required this.phone, required this.expiresIn});

  factory OtpChallenge.fromJson(Map<String, dynamic> json) => OtpChallenge(
        phone: json['phone'] ?? json['email'] ?? '',
        expiresIn: json['expires_in'] ?? 60,
      );
}
