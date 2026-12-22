import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kelola/app_version.dart';
import 'package:kelola/data/db/database.dart';
import 'package:kelola/data/fleet/fleet_probe_selection_store.dart';
import 'package:kelola/data/hosts/coreos_ack_store.dart';
import 'package:kelola/data/k8s/cluster_kind_store.dart';
import 'package:kelola/data/services/service_lens_store.dart';
import 'package:kelola/data/vault/vault_store.dart';
import 'package:kelola/presentation/vault/vault_controller.dart';
import 'package:kelola/data/db/host_repository.dart';
import 'package:kelola/data/secrets/flutter_secure_secret_store.dart';
import 'package:kelola/data/secrets/secret_store.dart';
import 'package:kelola/data/db/tunnel_repository.dart';
import 'package:kelola/data/handoff/handoff_event_log.dart';
import 'package:kelola/data/handoff/revoke_runner.dart';
import 'package:kelola/data/handoff/rollout_runner.dart';
import 'package:kelola/data/handoff/verify_runner.dart';
import 'package:kelola/data/app_lock/app_lock_port.dart';
import 'package:kelola/data/app_lock/method_channel_app_lock.dart';
import 'package:kelola/data/keep_awake/wakelock_plus_port.dart';
import 'package:kelola/data/keystore/hardware_signer.dart';
import 'package:kelola/data/keystore/key_presence.dart';
import 'package:kelola/data/vault/vault_backup_file.dart';
import 'package:kelola/domain/exceptions.dart';
import 'package:kelola/data/keystore/method_channel_hardware_signer.dart';
import 'package:kelola/data/ssh/host_key_policy.dart';
import 'package:kelola/data/ssh/openssh_ecdsa.dart';
import 'package:kelola/data/ssh/session_pool.dart';
import 'package:kelola/data/ssh/tunnel_bridge.dart';
import 'package:kelola/data/ssh/tunnel_manager.dart';
import 'package:kelola/data/widget/home_widget_bridge.dart';
import 'package:kelola/data/llm/assist_service.dart';
import 'package:kelola/data/llm/dart_io_llm_http.dart';
import 'package:kelola/domain/hosts/host.dart';
import 'package:kelola/domain/keep_awake/keep_awake.dart';
import 'package:kelola/domain/incident/correlation.dart';
import 'package:kelola/domain/llm/preview_gate.dart';
import 'package:kelola/domain/llm/settings.dart';
import 'package:kelola/domain/search/inventory_search.dart';
import 'package:kelola/domain/tunnels/active_tunnel.dart';
import 'package:kelola/domain/tunnels/tunnel_close_reason.dart';
import 'package:kelola/domain/tunnels/tunnel_target.dart';
import 'package:kelola/domain/whats_new/whats_new.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'package:kelola/domain/entitlement/entitlement.dart';

export 'package:kelola/domain/entitlement/entitlement.dart'
    show entitlementProvider, entitlementRevisionProvider;

final databaseProvider = Provider<KelolaDatabase>((ref) {
  final db = KelolaDatabase();
  ref.onDispose(db.close);
  return db;
});

final secretStoreProvider = Provider<SecretStore>((ref) {
  return FlutterSecureSecretStore();
});

final hostRepositoryProvider = Provider<HostRepository>((ref) {
  return HostRepository(
    ref.watch(databaseProvider),
    secrets: ref.watch(secretStoreProvider),
  );
});

final hardwareSignerProvider = Provider<HardwareSigner>((ref) {
  return MethodChannelHardwareSigner();
});

final keyPresenceCheckProvider = Provider<KeyPresenceCheck>((ref) {
  return KeyPresenceCheck(
    signer: ref.watch(hardwareSignerProvider),
    repository: ref.watch(hostRepositoryProvider),
  );
});

/// M60.1: key alias → why it cannot sign on this phone. Runs at app start
/// (the host list watches it) and again whenever hosts change. Runtime only:
/// never stored. Also tells the pool, so those hosts get no SSH attempt.
final orphanedKeysProvider =
    FutureProvider<Map<String, KeyMissingReason>>((ref) async {
  final pool = ref.watch(sessionPoolProvider);
  // A key can also fail while signing (iOS cannot tell ahead of time).
  final sub = pool.keyFailureChanges.listen((_) => ref.invalidateSelf());
  ref.onDispose(sub.cancel);
  final generation = pool.keyResetGeneration;
  final hosts = await ref.watch(hostsProvider.future);
  final orphaned =
      await ref.watch(keyPresenceCheckProvider).orphanedAliases(hosts);
  if (generation != pool.keyResetGeneration) {
    // A new key was enrolled while this scan ran; its answer is stale.
    // regenerateKey already invalidated this provider for a fresh scan.
    return pool.keyFailureReasons;
  }
  pool.noteKeyFailures(orphaned, generation: generation);
  return {...pool.keyFailureReasons, ...orphaned};
});

/// M60.2: ids of hosts that last accepted a key other than this phone's
/// (`trustedKeyFp` known and different). Unknown hosts are left out. Runtime
/// only; recomputed when hosts or the device key change.
final hostsTrustingAnotherKeyProvider =
    FutureProvider<Set<String>>((ref) async {
  final hosts = await ref.watch(hostsProvider.future);
  var blob = ref.watch(enrollmentProvider.select((s) => s.publicBlob));
  if (blob == null) {
    final stored = await ref.watch(hostRepositoryProvider).loadDeviceKey();
    if (stored == null) {
      return const {};
    }
    try {
      blob = Uint8List.fromList(base64Decode(stored.blobB64));
    } on FormatException {
      return const {};
    }
  }
  return ref.watch(keyPresenceCheckProvider).hostsTrustingAnotherKey(
        hosts,
        OpensshEcdsaP256.fingerprintSha256(blob),
      );
});

final appLockPortProvider = Provider<AppLockPort>((ref) {
  return MethodChannelAppLock();
});

final appLockTimeoutProvider = FutureProvider<int>((ref) async {
  try {
    return await ref.watch(hostRepositoryProvider).appLockTimeoutSec();
  } catch (_) {
    return 0;
  }
});

final allowScreenshotsProvider = FutureProvider<bool>((ref) async {
  try {
    return await ref.watch(hostRepositoryProvider).allowScreenshots();
  } catch (_) {
    return false;
  }
});

final sessionLogRetentionProvider = FutureProvider<int>((ref) async {
  try {
    return await ref.watch(hostRepositoryProvider).sessionLogRetentionDays();
  } catch (_) {
    return 14;
  }
});

final appLockAvailableProvider = FutureProvider<bool>((ref) async {
  try {
    return await ref.watch(appLockPortProvider).canAuthenticate();
  } catch (_) {
    return false;
  }
});

final keepAwakeProvider = Provider<KeepAwake>((ref) {
  return KeepAwake(WakelockPlusPort());
});

final enrollmentProvider =
    NotifierProvider<EnrollmentController, EnrollmentState>(
  EnrollmentController.new,
);

class EnrollmentState {
  const EnrollmentState({this.publicBlob, this.authRequired = false, this.backendLabel});

  final Uint8List? publicBlob;
  final bool authRequired;
  final String? backendLabel;

  String? get authorizedKeysLine {
    final blob = publicBlob;
    if (blob == null) {
      return null;
    }
    return OpensshEcdsaP256.authorizedKeysLine(blob);
  }

  String? get oneLiner {
    final blob = publicBlob;
    if (blob == null) {
      return null;
    }
    return OpensshEcdsaP256.enrollmentOneLiner(blob);
  }
}

class EnrollmentController extends Notifier<EnrollmentState> {
  @override
  EnrollmentState build() => const EnrollmentState();

  Future<void> ensureKey() async {
    if (state.publicBlob != null) {
      return;
    }
    const alias = HostRepository.defaultKeyAlias;
    final signer = ref.read(hardwareSignerProvider);
    final repo = ref.read(hostRepositoryProvider);
    final exists = await signer.keyExists(alias);
    final stored = await repo.loadDeviceKey();
    if (exists && stored != null) {
      state = EnrollmentState(
        publicBlob: Uint8List.fromList(base64Decode(stored.blobB64)),
        backendLabel: stored.backend,
      );
      return;
    }
    if (!exists) {
      // M60.1: hosts already trust the lost key. A new key under the same
      // alias would hide that and spend auth attempts on every host, so only
      // Enroll a new key (regenerateKey) may replace it.
      final orphan = await ref.read(keyPresenceCheckProvider).missingOrphan(
            alias,
          );
      if (orphan != null) {
        throw orphan;
      }
    }
    await _generateAndStore();
    if (stored == null) {
      // First-run setup finished: this install starts on the current
      // version, so its What's new card is already "seen".
      await _markWhatsNewSeen();
    }
  }

  Future<void> _markWhatsNewSeen() async {
    final version = ref.read(appVersionProvider);
    if (version.isEmpty) {
      return;
    }
    await ref.read(hostRepositoryProvider).setSeenVersion(version);
    ref.invalidate(whatsNewProvider);
  }

  Future<void> regenerateKey() async {
    const alias = HostRepository.defaultKeyAlias;
    final signer = ref.read(hardwareSignerProvider);
    if (await signer.keyExists(alias)) {
      await signer.deleteKey(alias);
    }
    await ref.read(hostRepositoryProvider).clearDeviceKey();
    state = const EnrollmentState();
    await _generateAndStore();
    ref.read(sessionPoolProvider).clearKeyFailures();
    ref.invalidate(orphanedKeysProvider);
  }

  Future<void> _generateAndStore() async {
    final signer = ref.read(hardwareSignerProvider);
    const alias = HostRepository.defaultKeyAlias;
    final key = await signer.generateKey(alias);
    final q = OpensshEcdsaP256.pointFromSpki(key.publicKeySpki);
    final blob = OpensshEcdsaP256.publicBlobFromPoint(q);
    await ref.read(hostRepositoryProvider).saveDeviceKey(
          blobB64: base64Encode(blob),
          backend: key.backend.name,
        );
    state = EnrollmentState(
      publicBlob: blob,
      authRequired: key.authRequired,
      backendLabel: key.backend.name,
    );
  }
}

final hostKeyPolicyProvider = Provider<HostKeyPolicy>((ref) {
  return HostKeyPolicy(ref.watch(hostRepositoryProvider));
});

final correlationStoreProvider = Provider<CorrelationStore>((ref) {
  return CorrelationStore();
});

final homeWidgetBridgeProvider = Provider<HomeWidgetBridge>((ref) {
  return const MethodChannelHomeWidgetBridge();
});

final llmSettingsProvider = FutureProvider<LlmSettings>((ref) {
  return ref.watch(hostRepositoryProvider).loadLlmSettings();
});

final assistPreviewGateProvider = Provider<AssistPreviewGate>((ref) {
  return AssistPreviewGate();
});

final assistServiceProvider = Provider<AssistService>((ref) {
  return AssistService(
    http: DartIoLlmHttpClient(),
    gate: ref.watch(assistPreviewGateProvider),
  );
});

final sessionPoolProvider = Provider<SshSessionPool>((ref) {
  final pool = SshSessionPool(
    repository: ref.watch(hostRepositoryProvider),
    signer: ref.watch(hardwareSignerProvider),
    hostKeys: ref.watch(hostKeyPolicyProvider),
    correlation: ref.watch(correlationStoreProvider),
    publicBlob: () {
      final blob = ref.read(enrollmentProvider).publicBlob;
      if (blob == null) {
        throw HardwareSignerException('No hardware key generated yet');
      }
      return blob;
    },
  );
  ref.onDispose(pool.closeAll);
  return pool;
});

final tunnelRepositoryProvider = Provider<TunnelRepository>((ref) {
  return TunnelRepository(ref.watch(databaseProvider));
});

final tunnelBridgeProvider = Provider<TunnelBridge>((ref) {
  return MethodChannelTunnelBridge();
});

/// Clamped idle minutes from settings — resolved before [tunnelManagerProvider].
final tunnelIdleMinutesProvider = FutureProvider<int>((ref) {
  return ref.watch(tunnelRepositoryProvider).idleMinutes();
});

final tunnelManagerProvider = Provider<TunnelSessionApi>((ref) {
  final pool = ref.watch(sessionPoolProvider);
  // Awaited via FutureProvider: do not construct against default 10 while pending.
  final idleMinutes = ref.watch(tunnelIdleMinutesProvider).requireValue;

  final manager = TunnelManager(
    pool: pool,
    hosts: ref.watch(hostRepositoryProvider),
    idleMinutes: () => idleMinutes,
  );

  Future<void>? shuttingDown;
  Future<void> shutdown() {
    return shuttingDown ??= () async {
      try {
        await manager.dispose();
      } finally {
        if (identical(pool.closeTunnels, shutdown)) {
          pool.closeTunnels = null;
        }
      }
    }();
  }

  // Keep seam wired through dispose/closeAll so sessionPool.closeAll still
  // awaits tunnel teardown before disconnecting SSH clients.
  pool.closeTunnels = shutdown;

  ref.onDispose(() {
    unawaited(shutdown());
  });
  return manager;
});

/// Keeps FGS notification in sync and routes native Stop all / task-removed.
final tunnelFgsSyncProvider = Provider<TunnelFgsSync>((ref) {
  final bridge = ref.watch(tunnelBridgeProvider);
  final manager = ref.watch(tunnelManagerProvider);
  final sync = TunnelFgsSync(
    bridge: bridge,
    tunnels: manager.watch(),
  );
  sync.attach();
  bridge.setNativeHandler((event) async {
    switch (event) {
      case TunnelNativeEvent.stopAll:
        await manager.closeAll(reason: TunnelCloseReason.user);
      case TunnelNativeEvent.taskRemoved:
        await manager.closeAll(reason: TunnelCloseReason.termination);
    }
  });
  ref.onDispose(() {
    bridge.setNativeHandler(null);
    unawaited(sync.dispose());
  });
  return sync;
});

final activeTunnelsProvider = StreamProvider<List<ActiveTunnel>>((ref) async* {
  // Ensure idle minutes (and thus TunnelManager) are loaded before watching.
  await ref.watch(tunnelIdleMinutesProvider.future);
  // Ensure FGS sync + native handlers stay alive with the active list.
  ref.watch(tunnelFgsSyncProvider);
  yield* ref.watch(tunnelManagerProvider).watch();
});

final tunnelTargetsProvider =
    StreamProvider.family<List<TunnelTarget>, String>((ref, hostId) {
  return ref.watch(tunnelRepositoryProvider).watchForHost(hostId);
});

/// JSON file of free-fleet probe host ids. Widget tests have no path_provider
/// plugin; a per-scope memory store keeps those pumps from crashing. Production
/// always has the plugin.
final fleetProbeSelectionStoreProvider =
    FutureProvider<FleetProbeSelectionStore>((ref) async {
  try {
    final dir = await getApplicationSupportDirectory();
    return FleetProbeSelectionStore(
      File(p.join(dir.path, 'fleet_probe_selection.json')),
    );
  } on MissingPluginException {
    return FleetProbeSelectionStore.memory();
  }
});

/// M48: RHCOS first-connect acknowledgements, same storage shape as the
/// fleet selection (JSON file; memory in widget tests).
final coreOsAckStoreProvider = FutureProvider<CoreOsAckStore>((ref) async {
  try {
    final dir = await getApplicationSupportDirectory();
    return CoreOsAckStore(File(p.join(dir.path, 'coreos_node_ack.json')));
  } on MissingPluginException {
    return CoreOsAckStore.memory();
  }
});

/// M48: last trustworthy OpenShift/Kubernetes read per host, so the
/// dashboard tile matches the Kubernetes home title without SSH.
final clusterKindStoreProvider =
    FutureProvider<ClusterKindStore>((ref) async {
  try {
    final dir = await getApplicationSupportDirectory();
    return ClusterKindStore(File(p.join(dir.path, 'cluster_kind.json')));
  } on MissingPluginException {
    return ClusterKindStore.memory();
  }
});

/// M48: drop a removed host's cluster-kind entry. Cache only; never throws.
Future<void> forgetClusterKind(
  Future<ClusterKindStore> store,
  String hostId,
) async {
  try {
    await (await store).remove(hostId);
  } catch (_) {
    // Cache only.
  }
}

/// M52: last service detection per host, so the dashboard STACK section
/// and the fleet read it without SSH.
final serviceLensStoreProvider =
    FutureProvider<ServiceLensStore>((ref) async {
  try {
    final dir = await getApplicationSupportDirectory();
    return ServiceLensStore(
      File(p.join(dir.path, 'service_lens.json')),
      memoFile: File(p.join(dir.path, 'service_lens_memo.json')),
    );
  } on MissingPluginException {
    return ServiceLensStore.memory();
  }
});

/// M52: drop a removed host's service detection. Cache only; never throws.
Future<void> forgetServiceLens(
  Future<ServiceLensStore> store,
  String hostId,
) async {
  try {
    await (await store).remove(hostId);
  } catch (_) {
    // Cache only.
  }
}

class FleetProbeSelectionController extends AsyncNotifier<Set<String>?> {
  @override
  Future<Set<String>?> build() async {
    final hosts = await ref.watch(hostsProvider.future);
    final store = await ref.watch(fleetProbeSelectionStoreProvider.future);
    return store.read(hosts.map((host) => host.id).toSet());
  }

  Future<void> replace(Set<String> ids) async {
    final store = await ref.read(fleetProbeSelectionStoreProvider.future);
    await store.write(ids);
    state = AsyncData(ids);
  }
}

final fleetProbeSelectionProvider =
    AsyncNotifierProvider<FleetProbeSelectionController, Set<String>?>(
  FleetProbeSelectionController.new,
);

/// Live host membership and attention from Drift table watches.
final vaultStoreProvider = Provider<VaultStore>((ref) {
  return VaultStore(
    db: ref.watch(databaseProvider),
    hosts: ref.watch(hostRepositoryProvider),
    tunnels: ref.watch(tunnelRepositoryProvider),
    selectionOf: () => ref.read(fleetProbeSelectionStoreProvider.future),
    coreOsAckOf: () => ref.read(coreOsAckStoreProvider.future),
    clusterKindOf: () => ref.read(clusterKindStoreProvider.future),
  );
});

final vaultControllerProvider = Provider<VaultController>((ref) {
  return VaultController(
    store: ref.watch(vaultStoreProvider),
    entitlement: ref.watch(entitlementProvider),
  );
});

/// M60.3: system file picker for the backup file. Tests override it.
final backupFileIoProvider = Provider<BackupFileIo>(
  (ref) => const FilePickerBackupFileIo(),
);

/// M60.2: local `handoff_events` rows.
final handoffEventLogProvider = Provider<HandoffEventLog>((ref) {
  return HandoffEventLog(ref.watch(databaseProvider));
});

/// M60.2 old phone: a fresh rollout runner over the session pool. Handoff
/// code may only call `execute` on the pool, so the pool is handed to the
/// runner here and never reaches lib/presentation/handoff.
final handoffRolloutRunnerProvider = Provider<RolloutRunner Function()>((ref) {
  return () => RolloutRunner(
        pool: ref.read(sessionPoolProvider),
        log: ref.read(handoffEventLogProvider),
      );
});

/// M60.2 new phone: a fresh verify runner over the session pool (real key
/// logins through `verifyFreshKeyAuth`). Same reason as the rollout runner:
/// the pool never reaches lib/presentation/handoff.
final handoffVerifyRunnerProvider = Provider<VerifyRunner Function()>((ref) {
  return () => VerifyRunner(
        pool: ref.read(sessionPoolProvider),
        log: ref.read(handoffEventLogProvider),
      );
});

/// M60.2 new phone: a fresh revoke runner over the session pool. Same
/// reason as the runners above; `NewPhoneImport.revoke` is its only caller.
final handoffRevokeRunnerProvider = Provider<RevokeRunner Function()>((ref) {
  return () => RevokeRunner(
        pool: ref.read(sessionPoolProvider),
        log: ref.read(handoffEventLogProvider),
      );
});

final hostsProvider = StreamProvider<List<Host>>((ref) {
  return ref.watch(hostRepositoryProvider).watchList().map(sortByAttention);
});

final recentsProvider = StreamProvider<List<Host>>((ref) {
  return ref.watch(hostRepositoryProvider).watchRecentHosts();
});

final lastHostIdProvider = StreamProvider<String?>((ref) {
  return ref.watch(hostRepositoryProvider).watchLastHostId();
});

/// Release versionName for the What's new card. `''` unless the build passed
/// `--dart-define=APP_VERSION`; tests override it to exercise the card.
final appVersionProvider = Provider<String>((ref) => kelolaReleaseVersion);

/// Whether the Hosts screen shows the What's new card for this version.
final whatsNewProvider = AsyncNotifierProvider<WhatsNewController, bool>(
  WhatsNewController.new,
);

class WhatsNewController extends AsyncNotifier<bool> {
  @override
  Future<bool> build() async {
    final version = ref.watch(appVersionProvider);
    if (version.isEmpty) {
      return false;
    }
    final repo = ref.watch(hostRepositoryProvider);
    final onboarded = await repo.loadDeviceKey() != null;
    final seen = await repo.seenVersion();
    return whatsNewDue(onboarded, seen, version);
  }

  /// X on the card: hide now and persist, so a restart on the same version
  /// never brings it back.
  Future<void> dismiss() async {
    final version = ref.read(appVersionProvider);
    state = const AsyncData(false);
    if (version.isEmpty) {
      return;
    }
    await ref.read(hostRepositoryProvider).setSeenVersion(version);
  }
}
