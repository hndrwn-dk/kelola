import 'package:flutter_test/flutter_test.dart';
import 'package:kelola/domain/vault/passphrase_strength.dart';

/// M60.3 §4.2: backup passphrase rules.
void main() {
  test('fewer than 12 characters is too short', () {
    expect(passphraseStrength(''), PassphraseStrength.tooShort);
    expect(passphraseStrength('Abc123!xyz9'), PassphraseStrength.tooShort);
    expect(passphraseStrength('Abc123!xyz90'), isNot(PassphraseStrength.tooShort));
  });

  test('repeats and single-class short strings are weak', () {
    expect(passphraseStrength('aaaaaaaaaaaa'), PassphraseStrength.weak);
    expect(passphraseStrength('abababababab'), PassphraseStrength.weak);
    expect(passphraseStrength('123412341234'), PassphraseStrength.weak);
    expect(passphraseStrength('passwordpass'), PassphraseStrength.weak);
  });

  test('mixed classes are fair, long or many words are strong', () {
    expect(passphraseStrength('Kelola2026xy'), PassphraseStrength.fair);
    expect(
      passphraseStrength('correct horse battery staple'),
      PassphraseStrength.strong,
    );
    expect(passphraseStrength('Tr0ub4dor&3-Kelola!'), PassphraseStrength.strong);
    expect(passphraseStrength('lowercaseonlybutverylong'), PassphraseStrength.strong);
  });

  test('a weak or short passphrase cannot seal a backup', () {
    expect(passphraseAccepted('aaaaaaaaaaaa'), isFalse);
    expect(passphraseAccepted('short'), isFalse);
    expect(passphraseAccepted('Kelola2026xy'), isTrue);
  });

  test('every strength has a one-line label', () {
    for (final s in PassphraseStrength.values) {
      expect(passphraseStrengthLabel(s), isNotEmpty);
      expect(passphraseStrengthLabel(s), isNot(contains('\n')));
    }
    expect(
      passphraseStrengthLabel(PassphraseStrength.tooShort),
      'Too short: use at least 12 characters',
    );
  });

  test('export check: length, strength, then confirm must match', () {
    expect(
      backupPassphraseError('short', 'short'),
      'Use at least 12 characters.',
    );
    expect(
      backupPassphraseError('aaaaaaaaaaaa', 'aaaaaaaaaaaa'),
      'Too easy to guess. Add words or mix in numbers and symbols.',
    );
    expect(
      backupPassphraseError('Kelola2026xy', 'Kelola2026xz'),
      "The passphrases don't match.",
    );
    expect(backupPassphraseError('Kelola2026xy', 'Kelola2026xy'), isNull);
  });
}
