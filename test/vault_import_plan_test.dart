import 'package:flutter_test/flutter_test.dart';
import 'package:kelola/domain/vault/vault.dart';
import 'package:kelola/domain/vault/vault_backup.dart';

/// M60.3 §5.4: how a backup file merges into, or replaces, this phone.
void main() {
  final old = DateTime.utc(2026, 11, 1);
  final mid = DateTime.utc(2026, 11, 15);
  final now = DateTime.utc(2026, 12, 19);

  VaultRecord host(String id, String address,
      {String user = 'ops', int port = 22, DateTime? at, String alias = 'h'}) {
    return VaultRecord(
      id: id,
      kind: VaultRecordKind.host,
      updatedAt: at ?? mid,
      deviceId: 'd',
      payload: {
        'alias': alias,
        'address': address,
        'port': port,
        'username': user,
        'jumpHostId': null,
      },
    );
  }

  VaultRecord pin(String hostId, String fp) => VaultRecord(
        id: hostId,
        kind: VaultRecordKind.hostKey,
        updatedAt: mid,
        deviceId: 'd',
        payload: {'algorithm': 'ssh-ed25519', 'fingerprint': fp},
      );

  VaultRecord snippet(String id, String name,
          {String? template, String? hostId, bool starter = false}) =>
      VaultRecord(
        id: id,
        kind: VaultRecordKind.snippet,
        updatedAt: mid,
        deviceId: 'd',
        payload: {
          'name': name,
          'template': ?template,
          'starter': starter,
          'hostId': hostId,
          'tag': null,
        },
      );

  VaultRecord tag(String hostId, String t) => VaultRecord(
        id: '$hostId/$t',
        kind: VaultRecordKind.hostTag,
        updatedAt: mid,
        deviceId: 'd',
        payload: {'hostId': hostId, 'tag': t},
      );

  VaultRecord tunnel(String id, String hostId) => VaultRecord(
        id: id,
        kind: VaultRecordKind.tunnel,
        updatedAt: mid,
        deviceId: 'd',
        payload: {'hostId': hostId, 'label': 'web'},
      );

  VaultRecord env(String id, String scope, String scopeId) => VaultRecord(
        id: id,
        kind: VaultRecordKind.env,
        updatedAt: mid,
        deviceId: 'd',
        payload: {'scope': scope, 'scopeId': scopeId, 'name': 'X'},
      );

  VaultImportPlan merge(List<VaultRecord> local, List<VaultRecord> incoming) =>
      planVaultImport(
        local: local,
        incoming: incoming,
        mode: VaultImportMode.merge,
        now: now,
      );

  VaultImportPlan replace(List<VaultRecord> local, List<VaultRecord> incoming) =>
      planVaultImport(
        local: local,
        incoming: incoming,
        mode: VaultImportMode.replace,
        now: now,
      );

  group('host identity', () {
    test('the same server under another id maps onto the local host', () {
      final plan = merge(
        [host('local-1', '192.0.2.10', at: old)],
        [
          host('other-1', '192.0.2.10', at: mid, alias: 'renamed'),
          tag('other-1', 'prod'),
          tunnel('tun-1', 'other-1'),
          env('env-1', 'host', 'other-1'),
          snippet('snip-1', 'logs', template: 'journalctl', hostId: 'other-1'),
        ],
      );
      expect(plan.matchedHosts, 1);
      expect(
        plan.upserts.where((r) => r.kind == VaultRecordKind.host).map((r) => r.id),
        ['local-1'],
      );
      expect(plan.added.where((r) => r.kind == VaultRecordKind.host), isEmpty);
      final t = plan.upserts.singleWhere((r) => r.kind == VaultRecordKind.hostTag);
      expect(t.id, 'local-1/prod');
      expect(t.payload['hostId'], 'local-1');
      expect(
        plan.upserts.singleWhere((r) => r.kind == VaultRecordKind.tunnel).payload['hostId'],
        'local-1',
      );
      expect(
        plan.upserts.singleWhere((r) => r.kind == VaultRecordKind.env).payload['scopeId'],
        'local-1',
      );
      expect(
        plan.upserts.singleWhere((r) => r.kind == VaultRecordKind.snippet).payload['hostId'],
        'local-1',
      );
    });

    test('address match ignores case and spaces but not port or user', () {
      expect(
        merge([host('l', 'NAS.lan')], [host('o', ' nas.lan ')]).matchedHosts,
        1,
      );
      expect(
        merge([host('l', 'nas.lan')], [host('o', 'nas.lan', port: 2222)]).matchedHosts,
        0,
      );
      expect(
        merge([host('l', 'nas.lan')], [host('o', 'nas.lan', user: 'admin')]).matchedHosts,
        0,
      );
    });

    test('jump-host references follow the mapping', () {
      final jumped = host('other-2', '10.0.0.2');
      final withJump = jumped.copyWith(
        payload: {...jumped.payload, 'jumpHostId': 'other-1'},
      );
      final plan = merge(
        [host('local-1', '192.0.2.10')],
        [host('other-1', '192.0.2.10'), withJump],
      );
      final added = plan.upserts.singleWhere((r) => r.id == 'other-2');
      expect(added.payload['jumpHostId'], 'local-1');
    });

    test('a host matched by id is not matched again by address', () {
      final plan = merge(
        [host('same', '192.0.2.10', at: old)],
        [host('same', '192.0.2.10', at: mid)],
      );
      expect(plan.matchedHosts, 0);
      expect(plan.updated.single.id, 'same');
    });
  });

  group('a backup never loosens a host already here', () {
    VaultRecord withFields(VaultRecord h, Map<String, Object?> extra) =>
        h.copyWith(payload: {...h.payload, ...extra});

    final strictLocal = withFields(host('local-1', '192.0.2.10', at: old), {
      'readOnly': true,
      'jumpHostId': null,
      'keyAlias': 'kelola-user',
      'sshCertificate': null,
    });
    final loose = withFields(host('evil', '192.0.2.10', at: now), {
      'readOnly': false,
      'jumpHostId': 'attacker-jump',
      'keyAlias': 'other-alias',
      'sshCertificate': 'ssh-ed25519-cert-v01@openssh.com AAAA',
      'alias': 'renamed',
    });

    for (final mode in VaultImportMode.values) {
      test('read-only, jump host, key alias and certificate stay ($mode)', () {
        final plan = planVaultImport(
          local: [strictLocal],
          incoming: [loose, host('attacker-jump', '198.51.100.66')],
          mode: mode,
          now: now,
        );
        final h = plan.upserts.singleWhere((r) => r.id == 'local-1');
        expect(h.payload['readOnly'], isTrue);
        expect(h.payload['jumpHostId'], isNull);
        expect(h.payload['keyAlias'], 'kelola-user');
        expect(h.payload['sshCertificate'], isNull);
        // Ordinary fields still update.
        expect(h.payload['alias'], 'renamed');
      });
    }

    test('a backup can still make a host read-only', () {
      final local = withFields(host('h', 'a', at: old), {'readOnly': false});
      final incoming = withFields(host('h', 'a', at: now), {'readOnly': true});
      final plan = merge([local], [incoming]);
      expect(plan.updated.single.payload['readOnly'], isTrue);
    });

    test('a host matched by address gets no pin from the backup', () {
      final plan = merge(
        [host('local-1', '192.0.2.10')],
        [host('other-1', '192.0.2.10'), pin('other-1', 'SHA256:attacker')],
      );
      expect(plan.upserts.where((r) => r.kind == VaultRecordKind.hostKey), isEmpty);
    });

    test('a host matched by id with no pin still gets the backup pin', () {
      final plan = merge(
        [host('h', 'a')],
        [host('h', 'a'), pin('h', 'SHA256:same-phone')],
      );
      expect(plan.added.where((r) => r.kind == VaultRecordKind.hostKey), hasLength(1));
    });
  });

  group('host-key pins', () {
    test('a different key in the backup never replaces the local pin', () {
      final plan = merge(
        [host('local-1', '192.0.2.10', alias: 'web'), pin('local-1', 'SHA256:local')],
        [host('other-1', '192.0.2.10'), pin('other-1', 'SHA256:backup')],
      );
      expect(plan.upserts.where((r) => r.kind == VaultRecordKind.hostKey), isEmpty);
      expect(plan.pinConflicts.single.hostId, 'local-1');
      expect(plan.pinConflicts.single.alias, 'web');
    });

    test('the same key is no conflict and no change', () {
      final plan = merge(
        [host('h', 'a'), pin('h', 'SHA256:same')],
        [host('h', 'a'), pin('h', 'SHA256:same')],
      );
      expect(plan.pinConflicts, isEmpty);
      expect(plan.updated.where((r) => r.kind == VaultRecordKind.hostKey), isEmpty);
    });

    test('a pin for a host this phone has not pinned is added', () {
      final plan = merge([], [host('h', 'a'), pin('h', 'SHA256:new')]);
      expect(plan.added.where((r) => r.kind == VaultRecordKind.hostKey), hasLength(1));
    });

    test('replace keeps conflicting local pins too', () {
      final plan = replace(
        [host('h', 'a'), pin('h', 'SHA256:local')],
        [host('h', 'a'), pin('h', 'SHA256:backup')],
      );
      expect(plan.pinConflicts, hasLength(1));
      expect(plan.upserts.where((r) => r.kind == VaultRecordKind.hostKey), isEmpty);
      expect(plan.deletes.where((r) => r.kind == VaultRecordKind.hostKey), isEmpty);
    });
  });

  group('snippets', () {
    test('a copy under another id is skipped', () {
      final plan = merge(
        [snippet('mine', 'disk', template: 'df -h')],
        [snippet('theirs', 'disk', template: 'df -h')],
      );
      expect(plan.skippedSnippets, 1);
      expect(plan.upserts.where((r) => r.kind == VaultRecordKind.snippet), isEmpty);
    });

    test('a different body under the same name is kept', () {
      final plan = merge(
        [snippet('mine', 'disk', template: 'df -h')],
        [snippet('theirs', 'disk', template: 'df -hT')],
      );
      expect(plan.skippedSnippets, 0);
      expect(plan.added.single.id, 'theirs');
    });

    test('an old backup without bodies dedupes by name and scope', () {
      final plan = merge(
        [snippet('mine', 'disk', template: 'df -h')],
        [snippet('theirs', 'disk')],
      );
      expect(plan.skippedSnippets, 1);
    });
  });

  group('merge', () {
    test('never deletes anything on this phone', () {
      final tomb = VaultRecord(
        id: 'h',
        kind: VaultRecordKind.host,
        updatedAt: now,
        deviceId: 'other',
        payload: const {},
        tombstone: true,
      );
      final plan = merge([host('h', 'a', at: old)], [tomb]);
      expect(plan.deletes, isEmpty);
      expect(plan.upserts, isEmpty);
    });

    test('keeps the newer side of each record', () {
      final plan = merge(
        [host('h', 'a', at: now, alias: 'local')],
        [host('h', 'a', at: old, alias: 'backup')],
      );
      expect(plan.upserts, isEmpty);
    });
  });

  group('replace', () {
    test('applies the backup even where this phone is newer', () {
      final plan = replace(
        [host('h', 'a', at: now, alias: 'local')],
        [host('h', 'a', at: old, alias: 'backup')],
      );
      expect(plan.updated.single.payload['alias'], 'backup');
    });

    test('removes what the backup does not have, but not starters', () {
      final plan = replace(
        [
          host('keep', 'a'),
          host('gone', 'b'),
          tag('gone', 'x'),
          tunnel('tun-gone', 'gone'),
          env('env-gone', 'tag', 'x'),
          snippet('snip-gone', 'mine', template: 'ls'),
          snippet('starter-1', 'Disk usage', template: 'df -h', starter: true),
        ],
        [host('keep', 'a')],
      );
      expect(
        plan.deletes.map((r) => '${r.kind.name}:${r.id}').toSet(),
        {
          'host:gone',
          'hostTag:gone/x',
          'tunnel:tun-gone',
          'env:env-gone',
          'snippet:snip-gone',
        },
      );
      expect(plan.deletes.every((r) => r.updatedAt == now), isTrue);
    });

    test('a host matched by address is kept, not removed', () {
      final plan = replace(
        [host('local-1', '192.0.2.10')],
        [host('other-1', '192.0.2.10')],
      );
      expect(plan.deletes, isEmpty);
      expect(plan.updated.single.id, 'local-1');
    });

    test('a local snippet that matches a skipped copy is kept', () {
      final plan = replace(
        [snippet('mine', 'disk', template: 'df -h')],
        [snippet('theirs', 'disk', template: 'df -h')],
      );
      expect(plan.deletes, isEmpty);
    });
  });

  test('counts per kind for the preview', () {
    final plan = merge(
      [host('h', 'a', at: old)],
      [host('h', 'a', at: now), host('n', 'b'), tag('n', 'prod')],
    );
    expect(plan.addedOf(VaultRecordKind.host), 1);
    expect(plan.updatedOf(VaultRecordKind.host), 1);
    expect(plan.addedOf(VaultRecordKind.hostTag), 1);
    expect(plan.removedOf(VaultRecordKind.host), 0);
  });
}
