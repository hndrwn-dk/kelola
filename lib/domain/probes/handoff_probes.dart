import 'package:kelola/domain/facts/host_facts.dart';
import 'package:kelola/domain/handoff/handoff_results.dart';
import 'package:kelola/domain/handoff/handoff_scripts.dart';
import 'package:kelola/domain/probes/probe.dart';
import 'package:kelola/domain/risk/risk_level.dart';

/// M60.2 handoff probes. The command is a constant script; the key material
/// goes on stdin ([stdinBytes]), never into the command or the audit log.

/// Old phone: adds the new phone's key line to `~/.ssh/authorized_keys`.
class HandoffRolloutProbe extends Probe<RolloutResult> {
  /// Throws [ArgumentError] unless [keyLine] comes from [handoffKeyLine].
  HandoffRolloutProbe(this.keyLine) : stdinBytes = handoffRolloutStdin(keyLine);

  final String keyLine;

  /// Pass to `SshSessionPool.execute(stdinBytes: …)`.
  final List<int> stdinBytes;

  @override
  String command(HostFacts facts) => handoffShCommand(kHandoffRolloutScript);

  @override
  RolloutResult parse(String stdout, String stderr, int exitCode) =>
      parseRollout(exitCode, stdout);

  @override
  bool get needsSudo => false;

  @override
  RiskLevel get risk => RiskLevel.mutate;

  @override
  Duration get timeout => const Duration(seconds: 20);

  @override
  String get auditTitle => 'Add key for new phone';

  @override
  String auditCommand(HostFacts facts) => 'sh -c <handoff rollout script>';
}

/// New phone: removes the old phone's key, refusing if the new one is absent.
class HandoffRevokeProbe extends Probe<RevokeResult> {
  /// Throws [ArgumentError] unless both are allowed key parts and differ.
  HandoffRevokeProbe(this.oldKeyPart, this.newKeyPart)
      : stdinBytes = handoffRevokeStdin(oldKeyPart, newKeyPart);

  final String oldKeyPart;
  final String newKeyPart;

  /// Pass to `SshSessionPool.execute(stdinBytes: …)`.
  final List<int> stdinBytes;

  @override
  String command(HostFacts facts) => handoffShCommand(kHandoffRevokeScript);

  @override
  RevokeResult parse(String stdout, String stderr, int exitCode) =>
      parseRevoke(exitCode, stdout);

  @override
  bool get needsSudo => false;

  @override
  RiskLevel get risk => RiskLevel.destructive;

  @override
  Duration get timeout => const Duration(seconds: 20);

  @override
  String get auditTitle => 'Remove old phone key';

  @override
  String auditCommand(HostFacts facts) => 'sh -c <handoff revoke script>';
}

/// New phone: a key login that runs `true`. Reaching parse means the login
/// worked; a non-zero exit (forced command, restricted shell) still needs
/// manual setup.
class HandoffVerifyProbe extends Probe<VerifyResult> {
  const HandoffVerifyProbe();

  @override
  String command(HostFacts facts) => 'true';

  @override
  VerifyResult parse(String stdout, String stderr, int exitCode) =>
      exitCode == 0 ? VerifyResult.verified : VerifyResult.authFailed;

  @override
  bool get needsSudo => false;

  @override
  RiskLevel get risk => RiskLevel.read;

  @override
  Duration get timeout => const Duration(seconds: 20);

  @override
  String get auditTitle => 'Check new phone key';

  @override
  String auditCommand(HostFacts facts) => 'true';
}
