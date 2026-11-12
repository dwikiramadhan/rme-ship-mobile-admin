import 'package:bayan_rme/core/utils/password_policy.dart';
import 'package:flutter_test/flutter_test.dart';

// Same cases as the backend (app/service/password_policy_test.go) and both web admins.
void main() {
  String? check(String pw, {String? current}) => PasswordPolicy.error(
    pw,
    fullName: 'Siti Rahmawati',
    username: 'siti.rahma',
    email: 'srahma@example.com',
    current: current,
  );

  test('accepts strong passwords', () {
    for (final ok in [
      'Kapal!Sehat7',
      'Ombak#Biru42',
      'T3ngah-Laut!',
      'Jalan Pagi 7!',
    ]) {
      expect(check(ok), isNull, reason: ok);
    }
  });

  test('names what is missing or wrong', () {
    final cases = {
      'Ab1!': 'minimal 8 karakter',
      'kapal!sehat7': 'huruf besar',
      'KAPAL!SEHAT7': 'huruf kecil',
      'Kapal!Sehat': 'angka',
      'KapalSehat7': 'simbol',
      'kapalsehat': 'huruf besar, angka, simbol',
      ' Kapal!Sehat7': 'diawali atau diakhiri spasi',
      'Kapal!Sehat7${'x' * 61}': 'maksimal 72',
      'Bayan@2026': 'terlalu mudah ditebak',
      'P@ssw0rd1!': 'terlalu mudah ditebak',
      'Password123!': 'terlalu mudah ditebak',
      '#Welcome2026': 'terlalu mudah ditebak',
      'Aa1!Aa1!Aa1!': 'terlalu mudah ditebak',
      'Siti#Kapal88': 'nama, username, atau email',
      'Rahm@wati2026': 'nama, username, atau email',
      'Srahma!Laut9': 'nama, username, atau email',
    };
    cases.forEach((pw, want) => expect(check(pw), contains(want), reason: pw));
  });

  test('refuses reusing the current password', () {
    expect(
      check('Kapal!Sehat7', current: 'Kapal!Sehat7'),
      'Password baru harus berbeda dari password saat ini.',
    );
  });

  test('checklist ticks each rule; a space is not a symbol', () {
    Map<String, bool> ok(String pw) => {
      for (final c in PasswordPolicy.checks(pw)) c.key: c.ok,
    };
    expect(ok('').values.every((v) => !v), isTrue);
    expect(ok('Kapal!Sehat7').values.every((v) => v), isTrue);
    expect(ok('kapal sehat')['symbol'], isFalse);
  });

  test(
    'baseWord strips digits/symbols at the ends and undoes substitutions',
    () {
      expect(PasswordPolicy.baseWord('Bayan@2026'), 'bayan');
      expect(PasswordPolicy.baseWord('P@ssw0rd1!'), 'password');
      expect(PasswordPolicy.baseWord('!!Admin123'), 'admin');
      expect(PasswordPolicy.baseWord('Kapal!Sehat'), 'kapalisehat');
    },
  );
}
