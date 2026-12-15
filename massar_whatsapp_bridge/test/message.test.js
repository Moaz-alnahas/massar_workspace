import assert from 'node:assert/strict';
import { test } from 'node:test';
import { buildMessage, isValidOtp, maskPhone, normalizePhone } from '../src/message.js';

test('normalizePhone accepts international forms and returns digits only', () => {
  assert.equal(normalizePhone('963981174823'), '963981174823');
  assert.equal(normalizePhone('+963981174823'), '963981174823');
  assert.equal(normalizePhone('+963 981-174-823'), '963981174823');
  assert.equal(normalizePhone('00963981174823'), '963981174823');
  assert.equal(normalizePhone(963981174823), '963981174823');
});

test('normalizePhone rejects local, short, long and non-numeric input', () => {
  for (const bad of ['0981174823', '12345', '1234567890123456', 'abc', '', '  ', null, undefined, {}, [], '+', '9639811748x3']) {
    assert.equal(normalizePhone(bad), null, `should reject ${JSON.stringify(bad)}`);
  }
});

test('isValidOtp wants a string of 4 to 8 digits', () => {
  assert.equal(isValidOtp('482913'), true);
  assert.equal(isValidOtp('0000'), true);
  for (const bad of [482913, '123', '123456789', '12 456', 'abcdef', '', null, undefined]) {
    assert.equal(isValidOtp(bad), false, `should reject ${JSON.stringify(bad)}`);
  }
});

test('the message carries the code in Arabic and English', () => {
  const text = buildMessage('482913', 300);
  assert.match(text, /رمز التحقق الخاص بك في مسار: 482913/);
  assert.match(text, /Your Massar verification code: 482913/);
  assert.match(text, /صالح لمدة 5 دقائق/);
  assert.match(text, /Valid for 5 minutes/);
});

test('the validity is worded correctly for 1, 2, 5 and 11 minutes', () => {
  assert.match(buildMessage('111111', 60), /دقيقة واحدة.*\n.*Valid for 1 minute\./);
  assert.match(buildMessage('111111', 120), /دقيقتان/);
  assert.match(buildMessage('111111', 300), /5 دقائق/);
  assert.match(buildMessage('111111', 660), /11 دقيقة/);
  // Under a minute still says one minute rather than "0".
  assert.match(buildMessage('111111', 20), /Valid for 1 minute\./);
});

test('without a usable ttl the message just says not to share the code', () => {
  for (const ttl of [undefined, NaN, 0, -5]) {
    const text = buildMessage('482913', ttl);
    assert.doesNotMatch(text, /Valid for/);
    assert.match(text, /Do not share it with anyone/);
  }
});

test('maskPhone hides the middle of the number', () => {
  assert.equal(maskPhone('963981174823'), '+9639******23');
  assert.equal(maskPhone('123'), '***');
  assert.equal(maskPhone(null), '***');
});
