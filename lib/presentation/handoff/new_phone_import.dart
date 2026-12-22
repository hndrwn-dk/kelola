import 'dart:convert';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:kelola/data/db/host_repository.dart';
import 'package:kelola/data/handoff/handoff_event_log.dart';
import 'package:kelola/data/handoff/handoff_session_store.dart';
import 'package:kelola/data/handoff/incoming_handoff_file.dart';
import 'package:kelola/data/handoff/revoke_runner.dart';
import 'package:kelola/data/handoff/verify_runner.dart';
import 'package:kelola/data/keystore/hardware_signer.dart';
import 'package:kelola/data/ssh/host_key_policy.dart';
import 'package:kelola/data/ssh/openssh_ecdsa.dart';
import 'package:kelola/data/vault/vault_store.dart';
import 'package:kelola/domain/handoff/handoff_bundle.dart';
import 'package:kelola/domain/handoff/handoff_envelope.dart';
import 'package:kelola/domain/handoff/handoff_import.dart';
import 'package:kelola/domain/handoff/handoff_results.dart';
import 'package:kelola/domain/handoff/handoff_scripts.dart';
import 'package:kelola/domain/hosts/host.dart';
import 'package:kelola/domain/risk/risk_level.dart';
import 'package:kelola/domain/vault/vault.dart';
import 'package:kelola/domain/vault/vault_backup.dart';
import 'package:kelola/presentation/destructive_auth.dart';

/// M60.2 new phone (§3.9, §3.10): one received handoff file, from opening it
/// to checking each host. The file-code gate lives here, not only in the UI:
/// nothing is written before [confirmCodesMatch] with the file's own code.

/// Spec copy for a file this session cannot open (wrong, used up or expired
/// session, another phone's key, or a changed file).
const String kHandoffNotForSessionCopy =
    "This file wasn't made for this setup session";

/// Why a received file was not opened.
enum HandoffOpenError {
  notForSession,

  /// A passphrase backup (it opens from Settings, Open backup file).
  backup,
  damaged,
  newerVersion,
  tooLarge,
  unreadable,
  notKelola,
}

String handoffOpenErrorCopy(HandoffOpenError e) {
  return switch (e) {
    HandoffOpenError.notForSession => kHandoffNotForSessionCopy,
    HandoffOpenError.backup =>
      'This is a Kelola backup, not a file from your old phone. Open it '
          'from Settings with Open backup file.',
    HandoffOpenError.damaged =>
      'This file is damaged. Send it again from your old phone.',
    HandoffOpenError.newerVersion =>
      'This file comes from a newer Kelola. Update Kelola on this phone.',
    HandoffOpenError.tooLarge =>
      'This file is too large to be from your old phone.',
    HandoffOpenError.unreadable =>
      'Kelola could not read this file. Try Import file on the setup screen.',
    HandoffOpenError.notKelola =>
      'Kelola only opens .kelola files from your old phone.',
  };
}

/// Session-level `handoff_events` results the new phone writes (action
/// `bundle`, hostId null). Stored by name: never rename a value.
enum NewPhoneEventResult {
  /// The user said the file codes on the two phones differ.
  codeMismatch,

  /// The file was imported.
  imported,
}

/// [NewPhoneImport.importNow] before the user confirmed the file code.
class HandoffCodesNotConfirmed implements Exception {
  const HandoffCodesNotConfirmed();

  @override
  String toString() => 'HandoffCodesNotConfirmed';
}

/// [NewPhoneImport.importNow] found the setup session used up (another
/// import ran) or expired since the file was opened. The plaintext is dropped;
/// show [kHandoffNotForSessionCopy].
class HandoffSessionGone implements Exception {
  const HandoffSessionGone();

  @override
  String toString() => 'HandoffSessionGone';
}

/// [NewPhoneImport.revoke] was asked for a host that no real login with
/// this phone's key verified in this session (or for no host at all).
class HandoffRevokeNotVerified implements Exception {
  const HandoffRevokeNotVerified(this.hostIds);

  final Set<String> hostIds;

  @override
  String toString() => 'HandoffRevokeNotVerified(${hostIds.length})';
}

/// [NewPhoneImport.revoke] got a typed token other than the old phone's
/// label.
class HandoffRevokeTokenMismatch implements Exception {
  const HandoffRevokeTokenMismatch();

  @override
  String toString() => 'HandoffRevokeTokenMismatch';
}

/// [NewPhoneImport.revoke] found that a host's user, address or port on
/// this phone differs from what the login check reached.
class HandoffRevokeHostChanged implements Exception {
  const HandoffRevokeHostChanged(this.hostIds);

  final Set<String> hostIds;

  @override
  String toString() => 'HandoffRevokeHostChanged(${hostIds.length})';
}

/// Copy for [HandoffRevokeHostChanged].
const String kHandoffHostChangedCopy =
    'This host changed after the check. Check it again.';

/// [NewPhoneImport.verify] was called while another verify run was going.
class HandoffVerifyBusy implements Exception {
  const HandoffVerifyBusy();

  @override
  String toString() => 'HandoffVerifyBusy';
}

/// [NewPhoneImport.revoke] was called while another revoke was still
/// asking for presence or running.
class HandoffRevokeBusy implements Exception {
  const HandoffRevokeBusy();

  @override
  String toString() => 'HandoffRevokeBusy';
}

/// Plain words for each revoke outcome on the new phone (§3.11).
String revokeResultCopy(RevokeResult r) {
  return switch (r) {
    RevokeResult.revoked => 'Old key removed',
    RevokeResult.notPresent =>
      'The old key was not on this host. Nothing changed.',
    RevokeResult.symlink =>
      'The key file is a link. Nothing changed. Remove the old key by hand.',
    RevokeResult.notWritable =>
      'The key file is not writable. Nothing changed. Remove the old key '
          'by hand.',
    RevokeResult.refusedNoNewKey =>
      "Kept: this phone's key is not in that file",
    RevokeResult.oldKeyHasOptions =>
      'The old key has options on this host. Remove it by hand.',
    RevokeResult.failed =>
      'Could not remove the old key. Try again, or remove it by hand.',
    RevokeResult.readOnlyHost => 'Read-only host. Remove the old key by hand.',
    RevokeResult.unreachable => 'Could not reach the host. Try again.',
    RevokeResult.hostKeyMismatch =>
      'The host key changed. Check it before you remove anything.',
  };
}

/// One received file. Single use: a new file makes a new controller.
class NewPhoneImport {
  NewPhoneImport({
    required HandoffSessionStore sessions,
    required VaultStore vault,
    required HostRepository hosts,
    required HandoffEventLog log,
    required DateTime Function() now,
  }) : _sessions = sessions,
       _vault = vault,
       _hosts = hosts,
       _log = log,
       _now = now;

  final HandoffSessionStore _sessions;
  final VaultStore _vault;
  final HostRepository _hosts;
  final HandoffEventLog _log;
  final DateTime Function() _now;

  HandoffSession? _session;
  OpenedHandoff? _opened;
  HandoffBundleInfo? _info;
  String? _fileCode;
  bool _codesMatched = false;
  bool _imported = false;
  List<HandoffImportedHost> _importedHosts = const [];
  final Map<String, VerifyResult> _verify = {};
  final Map<String, RevokeResult> _revoke = {};

  /// Host id → where the passing login went (user, address, port, jump).
  final Map<String, String> _verifiedAs = {};

  /// A revoke is between its first check and the end of its run.
  bool _revokeBusy = false;

  /// A verify run is going.
  bool _verifyBusy = false;

  /// [importNow] is between its first check and its end.
  bool _importing = false;

  /// The setup session was used up by [importNow].
  bool _sessionTaken = false;

  /// This phone's device key fingerprint the opened file was sealed to.
  String? _ownKeyFp;

  /// The file is open (decrypted) and not yet imported or discarded.
  bool get isOpen => _opened != null;
  bool get codesMatched => _codesMatched;
  bool get imported => _imported;

  /// The session was used up but writing the import failed: this file can
  /// no longer be imported, so a new setup is needed.
  bool get sessionUsedUpWithoutImport => _sessionTaken && !_imported;

  /// A verify run is going; another one is refused until it ends.
  bool get verifying => _verifyBusy;

  /// What the old phone showed after sealing, from the file's header bytes.
  String? get fileCode => _fileCode;
  HandoffHeaderInfo? get header => _opened?.header;

  /// The old phone's key, label and rollout results. Kept after the import
  /// (no secrets: the old key is a public key) for verify and revoke.
  HandoffBundleInfo? get info => _info;

  /// This phone's label in the session that opened the file.
  String? get sessionLabel => _session?.label;
  List<HandoffImportedHost> get importedHosts => _importedHosts;

  /// Host id → the last verify result in this session.
  Map<String, VerifyResult> get verifyResults => Map.unmodifiable(_verify);

  /// Hosts where a real login with this phone's key worked in this session.
  /// Seam for revoke (Task 11): nothing else counts as verified.
  Set<String> get verifiedHostIds => {
    for (final e in _verify.entries)
      if (e.value == VerifyResult.verified) e.key,
  };

  bool isVerified(String hostId) => _verify[hostId] == VerifyResult.verified;

  /// Host id → the last revoke result in this session.
  Map<String, RevokeResult> get revokeResults => Map.unmodifiable(_revoke);

  /// Opens [file] with the live setup session. Returns null when it opened
  /// (the plaintext is then held for the code compare), or why not.
  /// [ownKeyFp] is this phone's device key fingerprint; the file must be
  /// sealed to it.
  Future<HandoffOpenError?> open(
    IncomingHandoffFile file, {
    required String? ownKeyFp,
  }) async {
    discard();
    final problem = file.problem;
    if (problem != null) {
      return switch (problem) {
        IncomingFileProblem.tooLarge => HandoffOpenError.tooLarge,
        IncomingFileProblem.unreadable => HandoffOpenError.unreadable,
        IncomingFileProblem.notKelola => HandoffOpenError.notKelola,
      };
    }
    final bytes = file.bytes!;
    if (bytes.length > kHandoffMaxFileBytes) {
      return HandoffOpenError.tooLarge;
    }
    final String raw;
    try {
      raw = utf8.decode(bytes);
    } on FormatException {
      return HandoffOpenError.notForSession;
    }
    if (_looksLikeBackup(raw)) {
      return HandoffOpenError.backup;
    }
    final session = await _sessions.current();
    if (session == null || ownKeyFp == null) {
      return HandoffOpenError.notForSession;
    }
    final OpenedHandoff opened;
    final HandoffBundleInfo info;
    try {
      opened = await openHandoff(raw, newEph: session.eph, n: session.n);
      if (opened.header.toKeyFp != ownKeyFp) {
        return HandoffOpenError.notForSession;
      }
      info = parseHandoffInfo(opened.plain);
    } on HandoffFileNotForSession {
      return HandoffOpenError.notForSession;
    } on HandoffFileDamaged {
      return HandoffOpenError.damaged;
    } on VaultVersionUnsupported {
      return HandoffOpenError.newerVersion;
    }
    _session = session;
    _opened = opened;
    _info = info;
    _fileCode = opened.fileCode;
    _ownKeyFp = ownKeyFp;
    return null;
  }

  /// The user tapped Codes match on the screen that showed [code]. Any other
  /// code is refused, so a stale screen cannot confirm another file.
  void confirmCodesMatch(String code) {
    if (_opened == null || _fileCode == null) {
      throw StateError('No open file to confirm');
    }
    if (code != _fileCode) {
      throw StateError('The confirmed code is not this file\'s code');
    }
    _codesMatched = true;
  }

  /// The user tapped They don't match: logs it, then drops the plaintext.
  Future<void> rejectCodes() async {
    final info = _info;
    final header = _opened?.header;
    discard();
    _info = null;
    if (header == null) {
      return;
    }
    try {
      await _log.record(
        role: 'new',
        peerLabel: info?.oldLabel ?? header.fromLabel,
        peerKeyFp: info?.oldKeyFp ?? '',
        action: 'bundle',
        result: NewPhoneEventResult.codeMismatch.name,
      );
    } catch (e) {
      debugPrint('handoff event log write failed: ${e.runtimeType}');
    }
  }

  /// What importing would do now (merge only, added hosts bound to this
  /// phone's key alias).
  Future<VaultImportPlan> preview() async {
    final opened = _opened;
    if (opened == null) {
      throw StateError('No open file');
    }
    return _plan(opened);
  }

  Future<VaultImportPlan> _plan(OpenedHandoff opened) async {
    final plan = planVaultImport(
      local: await _vault.localRecords(),
      incoming: opened.plain.records,
      mode: VaultImportMode.merge,
      now: _now(),
    );
    return withHandoffKeyAlias(plan, HostRepository.defaultKeyAlias);
  }

  /// Uses up the session, then merges the file into this phone, so the file
  /// cannot be imported again. Throws [HandoffCodesNotConfirmed] before
  /// Codes match, [StateError] without an open file, and
  /// [HandoffSessionGone] (plaintext dropped) when the session expired or
  /// another import used it up since [open].
  Future<List<HandoffImportedHost>> importNow() async {
    if (_importing) {
      throw StateError('An import is already running');
    }
    _importing = true;
    try {
      return await _importNow();
    } finally {
      _importing = false;
    }
  }

  Future<List<HandoffImportedHost>> _importNow() async {
    final opened = _opened;
    final session = _session;
    final info = _info;
    if (opened == null || session == null || info == null || _imported) {
      throw StateError('No open file to import');
    }
    if (!_codesMatched) {
      throw const HandoffCodesNotConfirmed();
    }
    final plan = await _plan(opened);
    // Claimed before writing: a second screen with a file for the same
    // session, or a code screen left open past the TTL, gets nothing.
    if (!await _sessions.takeIf(session.n)) {
      discard();
      _info = null;
      throw const HandoffSessionGone();
    }
    _sessionTaken = true;
    await _vault.applyPlan(plan);
    _imported = true;
    final incoming = opened.plain.records;
    _opened = null;
    _importedHosts = handoffImportedHosts(
      incoming: incoming,
      rollout: info.rollout,
      local: await _hosts.list(),
    );
    try {
      await _log.record(
        role: 'new',
        peerLabel: info.oldLabel,
        peerKeyFp: info.oldKeyFp,
        action: 'bundle',
        result: NewPhoneEventResult.imported.name,
      );
    } catch (e) {
      debugPrint('handoff event log write failed: ${e.runtimeType}');
    }
    return _importedHosts;
  }

  /// Checks [hosts] with a real key login. Only after the import, and one
  /// run at a time (so at most [kHandoffVerifyParallel] logins in all):
  /// [HandoffVerifyBusy] while another run is going. Host rows are read
  /// again from this phone, so a host edited since the import is checked
  /// as it is now; a host that is gone is skipped.
  Stream<VerifyProgress> verify(
    VerifyRunner runner,
    List<Host> hosts, {
    UnknownHostKeyHandler? onUnknownHostKey,
  }) {
    final info = _info;
    if (!_imported || info == null) {
      throw StateError('Import before checking hosts');
    }
    if (_verifyBusy) {
      throw const HandoffVerifyBusy();
    }
    _verifyBusy = true;
    return _runVerify(
      runner,
      [for (final h in hosts) h.id],
      info,
      onUnknownHostKey,
    );
  }

  Stream<VerifyProgress> _runVerify(
    VerifyRunner runner,
    List<String> ids,
    HandoffBundleInfo info,
    UnknownHostKeyHandler? onUnknownHostKey,
  ) async* {
    try {
      final byId = {for (final h in await _hosts.list()) h.id: h};
      final hosts = [
        for (final id in ids)
          if (byId[id] != null) byId[id]!,
      ];
      final target = {for (final h in hosts) h.id: _hostTarget(h)};
      for (final h in hosts) {
        _verify.remove(h.id);
        _verifiedAs.remove(h.id);
      }
      if (hosts.isEmpty) {
        return;
      }
      await for (final p in runner.check(
        hosts: hosts,
        peerLabel: info.oldLabel,
        peerKeyFp: info.oldKeyFp,
        onUnknownHostKey: onUnknownHostKey,
      )) {
        final result = p.result;
        if (p.state == VerifyState.done && result != null) {
          _verify[p.hostId] = result;
          final t = target[p.hostId];
          if (result == VerifyResult.verified && t != null) {
            _verifiedAs[p.hostId] = t;
          }
        }
        yield p;
      }
    } finally {
      _verifyBusy = false;
    }
  }

  /// Removes the old phone's key from [hostIds] (spec §3.11). Never
  /// automatic: the screen calls it after the user typed the old phone's
  /// label in the confirm sheet. In order, and before anything is sent:
  /// - every id must be [isVerified] now (a real key login with this
  ///   phone's key in this session), else [HandoffRevokeNotVerified];
  /// - [confirmedToken] must be the old phone's label exactly, else
  ///   [HandoffRevokeTokenMismatch];
  /// - [ownKeyPart] must be the key the file was sealed to (the script keeps
  ///   the file only if that key stays in it), else [ArgumentError];
  /// - a fresh presence prompt on [signer]; a refusal is rethrown.
  /// Host rows are read again from this phone, so a read-only host is
  /// never sent.
  Future<Stream<RevokeProgress>> revoke(
    RevokeRunner runner,
    Iterable<String> hostIds, {
    required String confirmedToken,
    required String ownKeyPart,
    required HardwareSigner signer,
  }) async {
    if (_revokeBusy) {
      throw const HandoffRevokeBusy();
    }
    _revokeBusy = true;
    try {
      final stream = await _startRevoke(
        runner,
        hostIds.toSet(),
        confirmedToken: confirmedToken,
        ownKeyPart: ownKeyPart,
        signer: signer,
      );
      return _recordRevoke(stream);
    } catch (_) {
      _revokeBusy = false;
      rethrow;
    }
  }

  Future<Stream<RevokeProgress>> _startRevoke(
    RevokeRunner runner,
    Set<String> ids, {
    required String confirmedToken,
    required String ownKeyPart,
    required HardwareSigner signer,
  }) async {
    final info = _info;
    final notVerified = {
      for (final id in ids)
        if (!isVerified(id)) id,
    };
    if (!_imported || info == null || ids.isEmpty || notVerified.isNotEmpty) {
      throw HandoffRevokeNotVerified(notVerified);
    }
    if (confirmedToken != info.oldLabel) {
      throw const HandoffRevokeTokenMismatch();
    }
    // Both key parts well-formed and different (throws ArgumentError), so a
    // bad key never reaches the presence prompt.
    handoffRevokeStdin(info.oldKey, ownKeyPart);
    final ownFp = _keyPartFp(ownKeyPart);
    if (ownFp == null || ownFp != _ownKeyFp) {
      throw ArgumentError('ownKeyPart is not this phone\'s key');
    }
    // Compared by the decoded blob, not the text: the old key must not be
    // this phone's own key in another spelling.
    if (_keyPartFp(info.oldKey) == ownFp) {
      throw ArgumentError('the old key is this phone\'s key');
    }
    final byId = {for (final h in await _hosts.list()) h.id: h};
    final hosts = <Host>[];
    final changed = <String>{};
    for (final id in ids) {
      final h = byId[id];
      if (h == null) {
        throw HandoffRevokeNotVerified({id});
      }
      if (_verifiedAs[id] != _hostTarget(h)) {
        changed.add(id);
      }
      hosts.add(h);
    }
    if (changed.isNotEmpty) {
      throw HandoffRevokeHostChanged(changed);
    }
    await requireDestructivePresence(
      signer,
      risk: RiskLevel.destructive,
      reason: "Remove the old phone's key from your hosts",
    );
    for (final id in ids) {
      _revoke.remove(id);
    }
    return runner.revoke(
      hosts: hosts,
      oldKeyPart: info.oldKey,
      newKeyPart: ownKeyPart,
      peerLabel: info.oldLabel,
      peerKeyFp: info.oldKeyFp,
    );
  }

  /// Keeps each result and frees [revoke] when the run ends or the
  /// listener cancels.
  Stream<RevokeProgress> _recordRevoke(Stream<RevokeProgress> s) async* {
    try {
      await for (final p in s) {
        final result = p.result;
        if (p.state == RevokeState.done && result != null) {
          _revoke[p.hostId] = result;
        }
        yield p;
      }
    } finally {
      _revokeBusy = false;
    }
  }

  /// Drops the opened plaintext and the code confirmation.
  void discard() {
    _opened = null;
    _fileCode = null;
    _codesMatched = false;
    if (!_imported) {
      _session = null;
    }
  }
}

/// Where a login to [h] goes. A verified host is revoked only while this
/// still matches.
String _hostTarget(Host h) =>
    '${h.username}@${h.address}:${h.port} via ${h.jumpHostId ?? '-'}';

/// `SHA256:…` of an OpenSSH `type base64` key part, or null when it does
/// not parse.
String? _keyPartFp(String keyPart) {
  final parts = keyPart.split(' ');
  if (parts.length != 2) {
    return null;
  }
  try {
    return OpensshEcdsaP256.fingerprintSha256(base64Decode(parts[1]));
  } on FormatException {
    return null;
  }
}

/// A passphrase backup is a JSON object with the vault header fields and no
/// envelope `format`.
bool _looksLikeBackup(String raw) {
  if (raw.length > kHandoffMaxFileBytes) {
    return false;
  }
  try {
    final m = jsonDecode(raw);
    return m is Map &&
        m['format'] == null &&
        (m.containsKey('vaultSchemaVersion') || m.containsKey('kdf'));
  } on FormatException {
    return false;
  }
}
