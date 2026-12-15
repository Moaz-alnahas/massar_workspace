/**
 * Pure helpers: phone-number cleanup and the text of the message.
 */

/**
 * Turns "+963 981-174-823" / "00963981174823" / "963981174823" into
 * "963981174823". Returns null when it is not a plausible international
 * number (8-15 digits, E.164). Local forms such as "0981174823" are rejected on
 * purpose: this service cannot know the country, Laravel normalises first.
 */
export function normalizePhone(input) {
  if (typeof input !== 'string' && typeof input !== 'number') return null;

  let digits = String(input).trim().replace(/[\s\-().]/g, '');
  if (digits.startsWith('+')) digits = digits.slice(1);
  else if (digits.startsWith('00')) digits = digits.slice(2);

  if (!/^[1-9][0-9]{7,14}$/.test(digits)) return null;
  return digits;
}

/** The code is 4-8 digits; anything else is not something Laravel sends. */
export function isValidOtp(otp) {
  return typeof otp === 'string' && /^[0-9]{4,8}$/.test(otp);
}

function arabicMinutes(n) {
  if (n === 1) return 'دقيقة واحدة';
  if (n === 2) return 'دقيقتان';
  if (n >= 3 && n <= 10) return `${n} دقائق`;
  return `${n} دقيقة`;
}

function englishMinutes(n) {
  return n === 1 ? '1 minute' : `${n} minutes`;
}

/** Arabic first, then English, like the app. */
export function buildMessage(otp, ttlSeconds) {
  const lines = [
    `رمز التحقق الخاص بك في مسار: ${otp}`,
    `Your Massar verification code: ${otp}`,
  ];

  if (Number.isFinite(ttlSeconds) && ttlSeconds > 0) {
    const minutes = Math.max(1, Math.round(ttlSeconds / 60));
    lines.push(
      '',
      `صالح لمدة ${arabicMinutes(minutes)}. لا تشاركه مع أحد.`,
      `Valid for ${englishMinutes(minutes)}. Do not share it with anyone.`,
    );
  } else {
    lines.push('', 'لا تشاركه مع أحد.', 'Do not share it with anyone.');
  }

  return lines.join('\n');
}

/** "963981174823" -> "+9639*******23": enough to tell requests apart in logs. */
export function maskPhone(phone) {
  if (!phone || phone.length < 7) return '***';
  return `+${phone.slice(0, 4)}${'*'.repeat(phone.length - 6)}${phone.slice(-2)}`;
}
