import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kelola/data/db/database.dart';
import 'package:kelola/data/db/host_repository.dart';
import 'package:kelola/data/db/tunnel_repository.dart';
import 'package:kelola/data/fleet/fleet_probe_selection_store.dart';
import 'package:kelola/data/vault/vault_store.dart';
import 'package:kelola/domain/vault/vault.dart';
import 'package:kelola/domain/vault/vault_backup.dart';
import 'package:kelola/domain/vault/vault_crypto.dart';
import 'package:sqlite3/sqlite3.dart';

/// M60.2 Task 2: schema 29 adds `hosts.trusted_key_fp` and `handoff_events`.
/// The fingerprint is per phone and never leaves it: not in a backup, not in
/// vault sync, and not writable from an incoming record.
void main() {
  const fp = 'SHA256:abcDEF123456789+/xyz';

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

  Future<Set<String>> columns(KelolaDatabase db, String table) async {
    final cols = await db.customSelect('PRAGMA table_info($table)').get();
    return cols.map((r) => r.read<String>('name')).toSet();
  }

  test('upgrade from 28 adds trusted_key_fp (null) and handoff_events', () async {
    final raw = sqlite3.openInMemory();
    raw.execute('''
CREATE TABLE hosts (
  id TEXT NOT NULL PRIMARY KEY,
  alias TEXT NOT NULL,
  address TEXT NOT NULL,
  port INTEGER NOT NULL DEFAULT 22,
  username TEXT NOT NULL,
  key_alias TEXT NOT NULL,
  created_at INTEGER NOT NULL
);
''');
    raw.execute(
      "INSERT INTO hosts (id, alias, address, username, key_alias, created_at) "
      "VALUES ('h1', 'web', '10.0.0.8', 'ops', 'k', 1700000000)",
    );
    raw.execute('PRAGMA user_version = 28');
    final db = KelolaDatabase.connect(NativeDatabase.opened(raw));
    addTearDown(db.close);
    await db.customSelect('SELECT 1').get();

    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.data['user_version'], 29);
    expect(await columns(db, 'hosts'), contains('trusted_key_fp'));
    final old = await db
        .customSelect("SELECT trusted_key_fp FROM hosts WHERE id = 'h1'")
        .get();
    expect(old, hasLength(1));
    expect(old.single.data['trusted_key_fp'], isNull);

    expect(
      await columns(db, 'handoff_events'),
      containsAll(<String>{
        'id',
        'timestamp_utc',
        'role',
        'peer_label',
        'peer_key_fp',
        'host_id',
        'action',
        'result',
        'error_excerpt',
      }),
    );
    final events = await db
        .customSelect('SELECT COUNT(*) AS c FROM handoff_events')
        .getSingle();
    expect(events.read<int>('c'), 0);
  });

  test('a fresh schema 29 database has both', () async {
    final db = KelolaDatabase.memory();
    addTearDown(db.close);
    expect(db.schemaVersion, 29);
    expect(await columns(db, 'hosts'), contains('trusted_key_fp'));
    expect(await columns(db, 'handoff_events'), contains('peer_key_fp'));
    expect(await db.select(db.handoffEvents).get(), isEmpty);
  });

  test(
    'setTrustedKeyFp stores the fingerprint and skips a repeat write',
    () async {
      final p = phone();
      final host = await p.hosts.insert(
        alias: 'web',
        address: '10.0.0.8',
        port: 22,
        username: 'ops',
      );
      expect((await p.hosts.get(host.id))!.trustedKeyFp, isNull);

      await p.hosts.setTrustedKeyFp(host.id, fp);
      expect((await p.hosts.get(host.id))!.trustedKeyFp, fp);

      final before = (await (p.db.select(
        p.db.hosts,
      )..where((t) => t.id.equals(host.id))).getSingle()).updatedAt;
      await p.hosts.setTrustedKeyFp(host.id, fp);
      final after = (await (p.db.select(
        p.db.hosts,
      )..where((t) => t.id.equals(host.id))).getSingle()).updatedAt;
      expect(after, before, reason: 'same value must not write');

      await p.hosts.setTrustedKeyFp(host.id, 'SHA256:other');
      expect((await p.hosts.get(host.id))!.trustedKeyFp, 'SHA256:other');
    },
  );

  test(
    'setting trustedKeyFp does not bump updatedAt (no vault churn)',
    () async {
      final p = phone();
      final host = await p.hosts.insert(
        alias: 'web',
        address: '10.0.0.8',
        port: 22,
        username: 'ops',
      );
      final before = (await (p.db.select(
        p.db.hosts,
      )..where((t) => t.id.equals(host.id))).getSingle()).updatedAt;
      await p.hosts.setTrustedKeyFp(host.id, fp);
      final after = (await (p.db.select(
        p.db.hosts,
      )..where((t) => t.id.equals(host.id))).getSingle()).updatedAt;
      expect(after, before);
    },
  );

  group('trustedKeyFp stays on this phone', () {
    Future<
      ({KelolaDatabase db, HostRepository hosts, VaultStore store, String id})
    >
    withFp() async {
      final p = phone();
      final host = await p.hosts.insert(
        alias: 'web',
        address: '10.0.0.8',
        port: 22,
        username: 'ops',
      );
      await p.hosts.setTrustedKeyFp(host.id, fp);
      return (db: p.db, hosts: p.hosts, store: p.store, id: host.id);
    }

    void expectClean(String json) {
      expect(json, isNot(contains('trustedKeyFp')));
      expect(json, isNot(contains('trusted_key_fp')));
      expect(json, isNot(contains(fp)));
      expect(json, isNot(contains('SHA256:')));
    }

    test('vault snapshot never carries trustedKeyFp', () async {
      final p = await withFp();
      final snap = await p.store.snapshot();
      expectClean(jsonEncode(encodeVaultPlaintext(snap)));
      final backup = await p.store.backupSnapshot(
        appVersion: '0.9.0 · build 1',
      );
      final backupJson = jsonEncode(encodeVaultPlaintext(backup));
      expect(backupJson, isNot(contains('trustedKeyFp')));
      expect(backupJson, isNot(contains(fp)));
    });

    test('vault sync (LAN/SFTP) never carries trustedKeyFp', () async {
      final p = await withFp();
      // What LAN and SFTP sync seal is VaultStore.snapshot().
      final snap = await p.store.snapshot();
      final host = snap.records.singleWhere((r) => r.id == p.id);
      expect(host.payload.containsKey('trustedKeyFp'), isFalse);
      expect(host.payload.values.whereType<String>(), isNot(contains(fp)));

      final blob = await sealVault(
        snap,
        'correct horse battery',
        params: VaultKdfParams.test,
      );
      final opened = await openVault(blob, 'correct horse battery');
      for (final r in opened.records) {
        expectClean(jsonEncode(r.payload));
      }
      expectClean(jsonEncode(encodeVaultPlaintext(opened)));
    });

    VaultRecord evilHost(
      String id, {
      String address = '10.0.0.8',
      String alias = 'web',
    }) => VaultRecord(
      id: id,
      kind: VaultRecordKind.host,
      updatedAt: DateTime.now().toUtc().add(const Duration(minutes: 5)),
      deviceId: 'other-phone',
      payload: {
        'alias': alias,
        'address': address,
        'port': 22,
        'username': 'ops',
        'keyAlias': 'k',
        'trustedKeyFp': 'SHA256:evil',
      },
    );

    Future<String?> storedFp(KelolaDatabase db, String id) async {
      final row = await (db.select(
        db.hosts,
      )..where((t) => t.id.equals(id))).getSingle();
      return row.trustedKeyFp;
    }

    test(
      'an incoming host record cannot set trustedKeyFp (applyPlan)',
      () async {
        final p = phone();
        // New host through the import planner.
        final plan = planVaultImport(
          local: await p.store.localRecords(),
          incoming: [evilHost('new-host', address: '10.9.9.9')],
          mode: VaultImportMode.merge,
          now: DateTime.now().toUtc(),
        );
        await p.store.applyPlan(plan);
        expect(await storedFp(p.db, 'new-host'), isNull);

        // Existing host with a real value: the newer incoming record renames
        // the host (so merge really applied it) but must not touch the pin.
        final existing = await withFp();
        final plan2 = planVaultImport(
          local: await existing.store.localRecords(),
          incoming: [evilHost(existing.id, alias: 'web-renamed')],
          mode: VaultImportMode.merge,
          now: DateTime.now().toUtc(),
        );
        await existing.store.applyPlan(plan2);
        expect((await existing.hosts.get(existing.id))!.alias, 'web-renamed');
        expect(await storedFp(existing.db, existing.id), fp);
      },
    );

    test(
      'an incoming host record cannot set trustedKeyFp (sync apply)',
      () async {
        final p = phone();
        final diff = diffVault(
          local: await p.store.localRecords(),
          incoming: [evilHost('new-host', address: '10.9.9.9')],
        );
        expect(diff.added, hasLength(1));
        await p.store.apply(diff);
        expect(await storedFp(p.db, 'new-host'), isNull);

        final existing = await withFp();
        final diff2 = diffVault(
          local: await existing.store.localRecords(),
          incoming: [evilHost(existing.id)],
        );
        expect(diff2.updated, hasLength(1));
        await existing.store.apply(diff2);
        expect(await storedFp(existing.db, existing.id), fp);
      },
    );
  });
}
