import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kelola/domain/handoff/handoff_bundle.dart';
import 'package:kelola/domain/handoff/handoff_envelope.dart';
import 'package:kelola/domain/handoff/handoff_results.dart';
import 'package:kelola/domain/handoff/ssh_public_key.dart';
import 'package:kelola/domain/vault/vault.dart';

String _p256KeyPart(int fill) {
  List<int> sshString(List<int> b) => [
        (b.length >> 24) & 0xff,
        (b.length >> 16) & 0xff,
        (b.length >> 8) & 0xff,
        b.length & 0xff,
        ...b,
      ];
  final blob = [
    ...sshString(utf8.encode('ecdsa-sha2-nistp256')),
    ...sshString(utf8.encode('nistp256')),
    ...sshString([0x04, ...List<int>.filled(64, fill)]),
  ];
  return 'ecdsa-sha2-nistp256 ${base64.encode(blob)}';
}

/// The real fingerprint of [_p256KeyPart] (7): the bundle checks it.
final _fp = sshKeyFingerprint(parseSshPublicKey(_p256KeyPart(7)));

void main() {
  final t = DateTime.utc(2026, 12, 21, 10);
  VaultRecord rec(
    String id,
    VaultRecordKind kind,
    Map<String, Object?> payload, {
    bool tombstone = false,
  }) =>
      VaultRecord(
        id: id,
        kind: kind,
        updatedAt: t,
        deviceId: 'old-device',
        payload: payload,
        tombstone: tombstone,
      );

  final records = [
    rec('h1', VaultRecordKind.host, {
      'alias': 'web-1',
      'address': '10.0.0.5',
      'port': 22,
      'username': 'deploy',
      'keyAlias': 'kelola-user',
      'jumpHostId': null,
      'readOnly': false,
      'note': 'prod',
      'sortOrder': 0,
      'sudoNeedsPassword': false,
      'agentForward': false,
      'sshCertificate': 'ssh-ed25519-cert-v01@openssh.com AAAACERTBLOB',
      'trustedKeyFp': 'SHA256:TRUSTEDFPVALUE',
    }),
    rec('h1', VaultRecordKind.hostKey, {
      'algorithm': 'ssh-ed25519',
      'fingerprint': 'SHA256:HOSTKEYFP',
    }),
    rec('h1/web', VaultRecordKind.hostTag, {'hostId': 'h1', 'tag': 'web'}),
    rec('s1', VaultRecordKind.snippet, {
      'name': 'disk',
      'template': 'df -h SNIPPET_BODY_MARKER',
      'starter': false,
      'hostId': null,
      'tag': null,
      'startup': false,
    }),
    rec('e1', VaultRecordKind.env, {
      'scope': 'host',
      'scopeId': 'h1',
      'name': 'TOKEN',
      'value': 'SECRET_ENV_VALUE',
    }),
    rec('prefs', VaultRecordKind.pref, {
      'widgetEnabled': true,
      'appLockTimeoutSec': 987654,
      'tunnelIdleMinutes': 10,
    }),
    rec('llm', VaultRecordKind.pref, {
      'llmEndpoint': 'https://llm.example/v1',
      'apiKey': 'SECRET_API_KEY',
      'approval': 'SECRET_APPROVAL',
      'approvals': ['SECRET_APPROVALS'],
      'publicKeySpkiB64': 'SECRET_SPKI',
      'password': 'SECRET_PASSWORD',
      'privateKey': 'SECRET_PRIVATE',
    }),
    rec('h-gone', VaultRecordKind.host, const {}, tombstone: true),
  ];

  final info = HandoffBundleInfo(
    oldKey: _p256KeyPart(7),
    oldLabel: 'Old Pixel',
    oldKeyFp: _fp,
    rollout: const {
      'h1': RolloutResult.added,
      'h2': RolloutResult.alreadyPresent,
      'h3': RolloutResult.readOnlyHost,
    },
  );

  String bundleJson() => jsonEncode(
        encodeVaultPlaintext(
          buildHandoffBundle(records: records, deviceId: 'old-device', info: info),
        ),
      );

  test('bundle carries no secrets, key aliases, certificates or tombstones', () {
    final json = bundleJson();
    for (final banned in [
      'SECRET_ENV_VALUE',
      'SECRET_API_KEY',
      'SECRET_APPROVAL',
      'SECRET_SPKI',
      'SECRET_PASSWORD',
      'SECRET_PRIVATE',
      'TRUSTEDFPVALUE',
      'kelola-user',
      'AAAACERTBLOB',
      '"keyAlias"',
      '"sshCertificate"',
      '"apiKey"',
      '"approval"',
      '"approvals"',
      '"publicKeySpkiB64"',
      '"trustedKeyFp"',
      '"appLockTimeoutSec"',
      '987654',
      'h-gone',
      '"tombstone":true',
    ]) {
      expect(json.contains(banned), isFalse, reason: banned);
    }
  });

  test('planted secrets in every record kind never reach the bundle', () {
    const planted = [
      'value',
      'password',
      'approval',
      'trustedKeyFp',
      'appLockTimeoutSec',
    ];
    final adversarial = [
      for (final kind in VaultRecordKind.values)
        rec('plant-${kind.name}', kind, {
          'name': 'KEPT_${kind.name}',
          for (final key in planted) key: 'PLANT_${kind.name}_$key',
        }),
    ];
    final json = jsonEncode(
      encodeVaultPlaintext(
        buildHandoffBundle(
          records: adversarial,
          deviceId: 'old-device',
          info: info,
        ),
      ),
    );
    for (final kind in VaultRecordKind.values) {
      for (final key in planted) {
        expect(json.contains('PLANT_${kind.name}_$key'), isFalse,
            reason: '${kind.name}.$key');
      }
    }
    for (final key in planted) {
      expect(json.contains('"$key"'), isFalse, reason: key);
    }
    // The records themselves survive (only the tombstone kind is dropped).
    for (final kind in VaultRecordKind.values) {
      expect(
        json.contains('KEPT_${kind.name}'),
        kind != VaultRecordKind.tombstone,
        reason: kind.name,
      );
    }
  });

  test('bundle keeps snippet bodies, hosts, pins, tags and env names', () {
    final plain =
        buildHandoffBundle(records: records, deviceId: 'old-device', info: info);
    final json = bundleJson();
    expect(json, contains('SNIPPET_BODY_MARKER'));
    expect(json, contains('"llmEndpoint"'));
    expect(plain.includeSecrets, isFalse);
    expect(plain.deviceId, 'old-device');
    expect(plain.records.any((r) => r.tombstone), isFalse);
    expect(plain.records.length, records.length - 1);
    final host = plain.records.firstWhere(
      (r) => r.kind == VaultRecordKind.host && r.id == 'h1',
    );
    expect(host.payload['address'], '10.0.0.5');
    expect(host.payload['username'], 'deploy');
    expect(host.payload.containsKey('keyAlias'), isFalse);
    expect(host.payload.containsKey('sshCertificate'), isFalse);
    final env = plain.records.firstWhere((r) => r.kind == VaultRecordKind.env);
    expect(env.payload['name'], 'TOKEN');
    expect(env.payload.containsKey('value'), isFalse);
    expect(plain.records.where((r) => r.kind == VaultRecordKind.hostKey), hasLength(1));
  });

  test('extras hold the handoff object with rollout names', () {
    final plain =
        buildHandoffBundle(records: records, deviceId: 'old-device', info: info);
    expect(plain.extras.keys, [kHandoffExtrasKey]);
    expect(plain.extras[kHandoffExtrasKey], {
      'oldKey': _p256KeyPart(7),
      'oldLabel': 'Old Pixel',
      'oldKeyFp': _fp,
      'rollout': {
        'h1': 'added',
        'h2': 'alreadyPresent',
        'h3': 'readOnlyHost',
      },
    });
  });

  test('parseHandoffInfo round trip through JSON', () {
    final decoded = decodeVaultPlaintext(
      Map<String, Object?>.from(jsonDecode(bundleJson()) as Map),
    );
    final back = parseHandoffInfo(decoded);
    expect(back.oldKey, info.oldKey);
    expect(back.oldLabel, info.oldLabel);
    expect(back.oldKeyFp, info.oldKeyFp);
    expect(back.rollout, info.rollout);
  });

  test('build refuses a bad old key', () {
    expect(
      () => buildHandoffBundle(
        records: records,
        deviceId: 'd',
        info: HandoffBundleInfo(
          oldKey: 'ssh-rsa AAAA',
          oldLabel: 'x',
          oldKeyFp: _fp,
          rollout: const {},
        ),
      ),
      throwsArgumentError,
    );
  });

  test('build refuses an oldKeyFp that is not the old key\'s', () {
    expect(
      () => buildHandoffBundle(
        records: records,
        deviceId: 'd',
        info: HandoffBundleInfo(
          oldKey: _p256KeyPart(7),
          oldLabel: 'x',
          oldKeyFp: sshKeyFingerprint(parseSshPublicKey(_p256KeyPart(8))),
          rollout: const {},
        ),
      ),
      throwsArgumentError,
    );
  });

  test('the fingerprint is SHA-256 of the blob, base64 without padding', () {
    expect(_fp, matches(RegExp(r'^SHA256:[A-Za-z0-9+/]{43}$')));
    expect(
      _fp,
      'SHA256:${base64.encode(sha256.convert(parseSshPublicKey(_p256KeyPart(7))).bytes).replaceAll('=', '')}',
    );
  });

  group('parseHandoffInfo rejects damaged extras', () {
    Map<String, Object?> good() => {
          'oldKey': _p256KeyPart(7),
          'oldLabel': 'Old Pixel',
          'oldKeyFp': _fp,
          'rollout': {'h1': 'added'},
        };
    VaultPlaintext withExtras(Map<String, Object?> extras) => VaultPlaintext(
          deviceId: 'd',
          includeSecrets: false,
          records: const [],
          extras: extras,
        );

    test('the good shape parses', () {
      final info = parseHandoffInfo(withExtras({kHandoffExtrasKey: good()}));
      expect(info.rollout, {'h1': RolloutResult.added});
    });

    test('a missing oldKeyFp is taken from the old key', () {
      final info = parseHandoffInfo(
        withExtras({kHandoffExtrasKey: good()..remove('oldKeyFp')}),
      );
      expect(info.oldKeyFp, _fp);
    });

    final cases = <String, Map<String, Object?>>{
      'missing handoff': {},
      'handoff not a map': {kHandoffExtrasKey: 'x'},
      'oldKey missing': {kHandoffExtrasKey: good()..remove('oldKey')},
      'oldKey not a string': {kHandoffExtrasKey: good()..['oldKey'] = 5},
      'oldKey bad type': {kHandoffExtrasKey: good()..['oldKey'] = 'ssh-rsa AAAA'},
      'oldKey with newline': {
        kHandoffExtrasKey: good()..['oldKey'] = '${_p256KeyPart(7)}\nssh-ed25519 A',
      },
      'oldKey with options': {
        kHandoffExtrasKey: good()..['oldKey'] = 'command="x" ${_p256KeyPart(7)}',
      },
      'oldKey with comment': {
        kHandoffExtrasKey: good()..['oldKey'] = '${_p256KeyPart(7)} me@host',
      },
      'oldLabel not a string': {kHandoffExtrasKey: good()..['oldLabel'] = 1},
      'oldKeyFp bad': {kHandoffExtrasKey: good()..['oldKeyFp'] = 'MD5:aa'},
      'oldKeyFp of another key': {
        kHandoffExtrasKey: good()
          ..['oldKeyFp'] =
              sshKeyFingerprint(parseSshPublicKey(_p256KeyPart(8))),
      },
      'oldKeyFp not a string': {kHandoffExtrasKey: good()..['oldKeyFp'] = 3},
      'rollout missing': {kHandoffExtrasKey: good()..remove('rollout')},
      'rollout not a map': {kHandoffExtrasKey: good()..['rollout'] = ['added']},
      'rollout unknown name': {
        kHandoffExtrasKey: good()..['rollout'] = {'h1': 'verified'},
      },
      'rollout value not a string': {
        kHandoffExtrasKey: good()..['rollout'] = {'h1': 1},
      },
      'rollout empty host id': {
        kHandoffExtrasKey: good()..['rollout'] = {'': 'added'},
      },
    };
    for (final entry in cases.entries) {
      test(entry.key, () {
        expect(
          () => parseHandoffInfo(withExtras(entry.value)),
          throwsA(isA<HandoffFileDamaged>()),
        );
      });
    }

    test('label is sanitized on read', () {
      final info = parseHandoffInfo(
        withExtras({kHandoffExtrasKey: good()..['oldLabel'] = "Old\n'Pixel'"}),
      );
      expect(info.oldLabel, 'OldPixel');
    });
  });
}
