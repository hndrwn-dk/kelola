/// M60.3 §4.2: rules for the passphrase that seals a backup file.
///
/// A rough local estimate (length, character classes, words, repeats), not a
/// dictionary check. Nothing leaves the phone.
enum PassphraseStrength { tooShort, weak, fair, strong }

const kBackupPassphraseMinLength = 12;

PassphraseStrength passphraseStrength(String value) {
  final text = value;
  if (text.runes.length < kBackupPassphraseMinLength) {
    return PassphraseStrength.tooShort;
  }
  if (text.runes.toSet().length < 5) {
    return PassphraseStrength.weak;
  }
  final words = text
      .split(RegExp(r'[\s\-_.]+'))
      .where((w) => w.runes.length >= 2)
      .length;
  final classes = [
    RegExp(r'[a-z]'),
    RegExp(r'[A-Z]'),
    RegExp(r'[0-9]'),
    RegExp(r'[^a-zA-Z0-9]'),
  ].where((r) => r.hasMatch(text)).length;
  final length = text.runes.length;
  if (words >= 4 || length >= 20 || (classes >= 3 && length >= 14)) {
    return PassphraseStrength.strong;
  }
  if (classes == 1 && length < 16) {
    return PassphraseStrength.weak;
  }
  return PassphraseStrength.fair;
}

bool passphraseAccepted(String value) {
  final s = passphraseStrength(value);
  return s == PassphraseStrength.fair || s == PassphraseStrength.strong;
}

String passphraseStrengthLabel(PassphraseStrength strength) {
  return switch (strength) {
    PassphraseStrength.tooShort => 'Too short: use at least 12 characters',
    PassphraseStrength.weak => 'Weak: easy to guess',
    PassphraseStrength.fair => 'Fair: longer or more words is better',
    PassphraseStrength.strong => 'Strong',
  };
}

/// The first problem with an export passphrase and its confirmation, or null
/// when both are fine.
String? backupPassphraseError(String passphrase, String confirm) {
  switch (passphraseStrength(passphrase)) {
    case PassphraseStrength.tooShort:
      return 'Use at least 12 characters.';
    case PassphraseStrength.weak:
      return 'Too easy to guess. Add words or mix in numbers and symbols.';
    case PassphraseStrength.fair:
    case PassphraseStrength.strong:
      break;
  }
  if (passphrase != confirm) {
    return "The passphrases don't match.";
  }
  return null;
}
