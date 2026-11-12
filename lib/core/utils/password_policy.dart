import 'dart:convert';

/// Kebijakan password untuk password baru / yang diganti. Sama dengan backend
/// (app/service/password_policy.go, penentu akhir), HQ web
/// (src/lib/password-policy.ts) dan web admin kapal (src/lib/passwordPolicy.js)
/// — ubah bersamaan.
class PasswordPolicy {
  PasswordPolicy._();

  static const minLength = 8;

  /// bcrypt mengabaikan byte setelah 72.
  static const maxBytes = 72;
  static const _personalMinLength = 4;
  static const _minDistinct = 5;

  /// Kata umum + angka/simbol (mis. "Bayan@2026", "P@ssw0rd1!") ditolak.
  static final Set<String> _weakWords =
      '''
    password passwd pass pasword qwerty qwertyuiop qwertz asdf asdfgh asdfghjkl zxcvbn zxcvbnm
    admin administrator superadmin root user username login guest temp test testing demo
    welcome letmein iloveyou master secret changeme default access monkey dragon sunshine
    football princess shadow trustno abc abcd abcde abcdef abcdefg
    rahasia sayang cinta bismillah indonesia jakarta merdeka selamat katasandi sandi
    bayan bayanpeduli bayanresources peduli rme rmebayan rmebayanpeduli doctorshare
    kapal rumahsakit rumahsakitkapal rskapal dokter perawat farmasi apoteker sehat medis
    hospital klinik'''
          .split(RegExp(r'\s+'))
          .where((w) => w.isNotEmpty)
          .toSet();

  static const _leet = {
    '@': 'a',
    '4': 'a',
    '8': 'b',
    '3': 'e',
    '1': 'i',
    '!': 'i',
    '0': 'o',
    r'$': 's',
    '5': 's',
    '7': 't',
    '+': 't',
  };

  static final _letter = RegExp(r'\p{L}', unicode: true);
  static final _edgeNonLetters = RegExp(r'^\P{L}+|\P{L}+$', unicode: true);
  static final _nonLetters = RegExp(r'\P{L}+', unicode: true);
  static final _upper = RegExp(r'\p{Lu}', unicode: true);
  static final _lower = RegExp(r'\p{Ll}', unicode: true);
  static final _digit = RegExp(r'\p{Nd}', unicode: true);
  static final _symbol = RegExp(r'[^\p{L}\p{Nd}\s]', unicode: true);

  static String _unleet(String s) =>
      s.split('').map((c) => _leet[c] ?? c).join();

  /// Password tanpa angka/simbol di depan & belakang, substitusi dikembalikan, huruf saja.
  static String baseWord(String password) {
    final trimmed = password.replaceAll(_edgeNonLetters, '');
    return _unleet(
      trimmed.toLowerCase(),
    ).split('').where((c) => _letter.hasMatch(c)).join();
  }

  static List<String> _personalParts({
    String? fullName,
    String? username,
    String? email,
  }) {
    final parts = (fullName ?? '').split(_nonLetters)..add(username ?? '');
    final mail = email ?? '';
    final at = mail.indexOf('@');
    if (at > 0) parts.add(mail.substring(0, at));
    return parts
        .map((s) => s.trim().toLowerCase())
        .where((s) => s.runes.length >= _personalMinLength)
        .toList();
  }

  /// Checklist yang tampil saat mengetik.
  static List<PasswordCheck> checks(String password) => [
    PasswordCheck(
      'length',
      'Minimal $minLength karakter',
      password.runes.length >= minLength,
    ),
    PasswordCheck('upper', 'Huruf besar (A–Z)', _upper.hasMatch(password)),
    PasswordCheck('lower', 'Huruf kecil (a–z)', _lower.hasMatch(password)),
    PasswordCheck('digit', 'Angka (0–9)', _digit.hasMatch(password)),
    PasswordCheck(
      'symbol',
      'Simbol (mis. ! @ # ?)',
      _symbol.hasMatch(password),
    ),
  ];

  static const _missing = {
    'length': 'minimal $minLength karakter',
    'upper': 'huruf besar',
    'lower': 'huruf kecil',
    'digit': 'angka',
    'symbol': 'simbol',
  };

  /// Alasan password melanggar kebijakan (kalimat), atau null bila aman.
  /// [current] (saat mengganti password) tidak boleh dipakai ulang.
  static String? error(
    String password, {
    String? fullName,
    String? username,
    String? email,
    String? current,
  }) {
    if (current != null && password == current) {
      return 'Password baru harus berbeda dari password saat ini.';
    }
    final missing = checks(
      password,
    ).where((c) => !c.ok).map((c) => _missing[c.key]!).toList();
    if (missing.isNotEmpty) {
      return 'Password harus memuat ${missing.join(', ')}.';
    }
    if (utf8.encode(password).length > maxBytes) {
      return 'Password maksimal $maxBytes karakter.';
    }
    if (password.trim() != password) {
      return 'Password tidak boleh diawali atau diakhiri spasi.';
    }
    if (password.runes.toSet().length < _minDistinct ||
        _weakWords.contains(baseWord(password))) {
      return 'Password terlalu mudah ditebak (mis. kata umum seperti "password" '
          'atau "bayan" ditambah angka/simbol). Gunakan kombinasi kata yang tidak umum.';
    }
    final lowered = password.toLowerCase();
    final normalized = _unleet(lowered);
    final personal = _personalParts(
      fullName: fullName,
      username: username,
      email: email,
    );
    if (personal.any((p) => lowered.contains(p) || normalized.contains(p))) {
      return 'Password tidak boleh memuat nama, username, atau email Anda.';
    }
    return null;
  }
}

class PasswordCheck {
  const PasswordCheck(this.key, this.label, this.ok);

  final String key;
  final String label;
  final bool ok;
}
