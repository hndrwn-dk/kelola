import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kelola/data/db/database.dart';
import 'package:kelola/data/db/host_repository.dart';
import 'package:kelola/data/db/tunnel_repository.dart';
import 'package:kelola/data/fleet/fleet_probe_selection_store.dart';
import 'package:kelola/data/vault/vault_store.dart';
import 'package:kelola/domain/host_env/host_env.dart';
import 'package:kelola/domain/snippets/snippet.dart';
import 'package:kelola/domain/vault/vault.dart';
import 'package:kelola/domain/vault/vault_backup.dart';
import 'package:kelola/domain/vault/vault_crypto.dart';

/// M60.3: a backup file written on one phone and restored on another.
void main() {
  ({KelolaDatabase db, HostRepository hosts, VaultStore store}) phone() {
    final db = KelolaDatabase.memory();
    addTearDown(db.close);
    final hosts = HostRepository(db);
    return (
      db: db,
      hosts: hosts,
      store: VaultStore(
        db: db,
        hosts: hosts,
        tunnels: TunnelRepository(db),
        selectionOf: () async => FleetProbeSelectionStore.memory(),
      ),
    );
  }

  Future<void> restore(
    VaultStore store,
    VaultPlaintext plain, {
    VaultImportMode mode = VaultImportMode.merge,
  }) async {
    final plan = planVaultImport(
      local: await store.localRecords(),
      incoming: plain.records,
      mode: mode,
      now: DateTime.now().toUtc(),
    );
    await store.applyPlan(plan);
  }

  test('a backup keeps snippet bodies but never env values', () async {
    final a = phone();
    await a.hosts.upsertSnippet(
      const Snippet(id: 'snip-1', name: 'disk', template: 'df -h'),
    );
    await a.hosts.upsertEnvBinding(
      const EnvBinding(
        id: 'env-1',
        scope: EnvScope.tag,
        scopeId: 'prod',
        name: 'TOKEN',
        value: 'hunter2',
      ),
    );
    final plain = await a.store.backupSnapshot(appVersion: '0.9.0 · build 127');
    final snippet = plain.records.singleWhere((r) => r.id == 'snip-1');
    expect(snippet.payload['template'], 'df -h');
    final env = plain.records.singleWhere((r) => r.id == 'env-1');
    expect(env.payload.containsKey('value'), isFalse);
    expect(plain.includeSecrets, isFalse);

    final b = phone();
    await restore(b.store, plain);
    final restored = (await b.hosts.listSnippets())
        .singleWhere((s) => s.id == 'snip-1');
    expect(restored.template, 'df -h');
  });

  test('vault sync still strips snippet bodies', () async {
    final a = phone();
    await a.hosts.upsertSnippet(
      const Snippet(id: 'snip-1', name: 'disk', template: 'df -h'),
    );
    final synced = await a.store.snapshot();
    expect(
      synced.records.singleWhere((r) => r.id == 'snip-1').payload,
      isNot(contains('template')),
    );
  });

  test('a backup records when, which build, and the key fingerprint', () async {
    final a = phone();
    final spki = base64Encode(List.generate(91, (i) => i));
    await a.hosts.saveDeviceKey(blobB64: spki, backend: 'strongbox');
    final plain = await a.store.backupSnapshot(
      appVersion: '0.9.0 · build 127',
      now: DateTime.utc(2026, 12, 19, 8),
    );
    final info = vaultBackupInfo(plain);
    expect(info.exportedAt, DateTime.utc(2026, 12, 19, 8));
    expect(info.appVersion, '0.9.0 · build 127');
    expect(info.exporterKeyFingerprint, vaultKeyFingerprint(spki));
    expect(info.exporterKeyFingerprint, startsWith('SHA256:'));
    // Only the fingerprint, never the key.
    expect(jsonEncode(plain.extras), isNot(contains(spki)));
    expect(await a.store.keyFingerprint(), vaultKeyFingerprint(spki));
  });

  test('the 0.9.0 fixture restores onto a fresh phone', () async {
    final plain = await openVault(
      File('test/fixtures/vault/v090_backup.kelola').readAsStringSync(),
      'fixture passphrase 0.9.0',
    );
    final b = phone();
    await restore(b.store, plain);
    final host = (await b.hosts.list()).single;
    expect(host.alias, 'web-090');
    expect(host.address, '192.0.2.10');
    // Imported hosts never arrive with agent forwarding on.
    expect(host.agentForward, isFalse);
    expect(await b.hosts.pinnedKey(host.id), isNotNull);
    expect((await b.hosts.listSnippets()).where((s) => s.id == 'snip-090-a'),
        hasLength(1));
  });

  test('restoring over an existing host keeps its local-only fields', () async {
    final b = phone();
    final host = await b.hosts.insert(
      alias: 'web',
      address: '192.0.2.10',
      port: 22,
      username: 'ops',
    );
    await b.hosts.setAgentForward(host.id, true);
    final createdAt = (await (b.db.select(b.db.hosts)
              ..where((t) => t.id.equals(host.id)))
            .getSingle())
        .createdAt;
    final plain = VaultPlaintext(
      deviceId: 'other',
      includeSecrets: false,
      records: [
        VaultRecord(
          id: host.id,
          kind: VaultRecordKind.host,
          updatedAt: DateTime.now().toUtc().add(const Duration(days: 1)),
          deviceId: 'other',
          payload: const {
            'alias': 'renamed',
            'address': '192.0.2.10',
            'port': 22,
            'username': 'ops',
            'agentForward': false,
          },
        ),
      ],
    );
    await restore(b.store, plain);
    final row = await (b.db.select(b.db.hosts)
          ..where((t) => t.id.equals(host.id)))
        .getSingle();
    expect(row.alias, 'renamed');
    expect(row.agentForward, isTrue);
    expect(row.createdAt, createdAt);
  });

  test('replace removes hosts the backup does not have', () async {
    final b = phone();
    await b.hosts.insert(alias: 'old', address: '10.0.0.1', port: 22, username: 'ops');
    final keep = await b.hosts.insert(
      alias: 'keep',
      address: '10.0.0.2',
      port: 22,
      username: 'ops',
    );
    final backup = VaultPlaintext(
      deviceId: 'other',
      includeSecrets: false,
      records: [
        VaultRecord(
          id: 'backup-id',
          kind: VaultRecordKind.host,
          updatedAt: DateTime.utc(2026, 1, 1),
          deviceId: 'other',
          payload: const {
            'alias': 'keep from backup',
            'address': '10.0.0.2',
            'port': 22,
            'username': 'ops',
          },
        ),
      ],
    );
    await restore(b.store, backup, mode: VaultImportMode.replace);
    final left = await b.hosts.list();
    expect(left.map((h) => h.id), [keep.id]);
    expect(left.single.alias, 'keep from backup');
    final tombs = await b.db.select(b.db.vaultTombstones).get();
    expect(tombs.map((t) => t.kind), contains('host'));
  });

  test('a conflicting pin stays as it was', () async {
    final b = phone();
    final host = await b.hosts.insert(
      alias: 'web',
      address: '192.0.2.10',
      port: 22,
      username: 'ops',
    );
    await b.db.into(b.db.hostKeys).insert(
          HostKeysCompanion.insert(
            hostId: host.id,
            algorithm: 'ssh-ed25519',
            fingerprint: 'SHA256:local',
            pinnedAt: DateTime.utc(2026, 1, 1),
          ),
        );
    final backup = VaultPlaintext(
      deviceId: 'other',
      includeSecrets: false,
      records: [
        VaultRecord(
          id: 'other-id',
          kind: VaultRecordKind.host,
          updatedAt: DateTime.utc(2026, 1, 1),
          deviceId: 'other',
          payload: const {
            'alias': 'web',
            'address': '192.0.2.10',
            'port': 22,
            'username': 'ops',
          },
        ),
        VaultRecord(
          id: 'other-id',
          kind: VaultRecordKind.hostKey,
          updatedAt: DateTime.utc(2026, 12, 1),
          deviceId: 'other',
          payload: const {'algorithm': 'ssh-ed25519', 'fingerprint': 'SHA256:backup'},
        ),
      ],
    );
    for (final mode in VaultImportMode.values) {
      final plan = planVaultImport(
        local: await b.store.localRecords(),
        incoming: backup.records,
        mode: mode,
        now: DateTime.now().toUtc(),
      );
      expect(plan.pinConflicts.single.alias, 'web');
      await b.store.applyPlan(plan);
      expect((await b.hosts.pinnedKey(host.id))!.fingerprint, 'SHA256:local');
    }
    expect(await b.hosts.list(), hasLength(1));
  });
}
