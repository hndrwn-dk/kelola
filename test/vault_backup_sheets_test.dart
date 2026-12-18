import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kelola/data/db/database.dart';
import 'package:kelola/data/db/host_repository.dart';
import 'package:kelola/data/db/tunnel_repository.dart';
import 'package:kelola/data/fleet/fleet_probe_selection_store.dart';
import 'package:kelola/data/keystore/hardware_signer.dart';
import 'package:kelola/data/vault/vault_backup_file.dart';
import 'package:kelola/data/vault/vault_store.dart';
import 'package:kelola/design/kelola_theme.dart';
import 'package:kelola/domain/snippets/snippet.dart';
import 'package:kelola/domain/vault/vault.dart';
import 'package:kelola/domain/vault/vault_backup.dart';
import 'package:kelola/domain/vault/vault_crypto.dart';
import 'package:kelola/presentation/vault/vault_backup_sheets.dart';
import 'package:kelola/providers.dart';

class _FakeFiles implements BackupFileIo {
  List<int>? saved;
  String? savedName;
  List<int>? toOpen;

  @override
  Future<bool> save({required String fileName, required List<int> bytes}) async {
    savedName = fileName;
    saved = bytes;
    return true;
  }

  @override
  Future<List<int>?> open() async => toOpen;
}

class _FakeSigner implements HardwareSigner {
  int presence = 0;
  bool refuse = false;

  @override
  Future<void> confirmPresence({String reason = ''}) async {
    presence++;
    if (refuse) {
      throw StateError('cancelled');
    }
  }

  @override
  Future<Uint8List> sign(String alias, Uint8List data) =>
      throw UnimplementedError();

  @override
  Future<bool> keyExists(String alias) async => true;

  @override
  Future<HardwareKey> generateKey(String alias) => throw UnimplementedError();

  @override
  Future<void> deleteKey(String alias) async {}
}

const _good = 'correct horse battery staple';

void main() {
  late KelolaDatabase db;
  late HostRepository hosts;
  late _FakeFiles files;
  late _FakeSigner signer;

  setUp(() {
    db = KelolaDatabase.memory();
    hosts = HostRepository(db);
    files = _FakeFiles();
    signer = _FakeSigner();
  });
  tearDown(() => db.close());

  Future<void> pump(
    WidgetTester tester,
    void Function(BuildContext, WidgetRef) onTap,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          vaultStoreProvider.overrideWithValue(
            VaultStore(
              db: db,
              hosts: hosts,
              tunnels: TunnelRepository(db),
              selectionOf: () async => FleetProbeSelectionStore.memory(),
            ),
          ),
          backupFileIoProvider.overrideWithValue(files),
          hardwareSignerProvider.overrideWithValue(signer),
        ],
        child: MaterialApp(
          theme: buildKelolaDarkTheme(),
          home: Scaffold(
            body: Consumer(
              builder: (context, ref, _) => Center(
                child: TextButton(
                  onPressed: () => onTap(context, ref),
                  child: const Text('go'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Argon2id runs for real, so let real time pass between frames.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump();
    }
    await tester.pumpAndSettle();
  }

  Future<void> typeExport(WidgetTester tester, String a, String b) async {
    await tester.enterText(find.byType(TextField).at(0), a);
    await tester.enterText(find.byType(TextField).at(1), b);
    await tester.pump();
  }

  group('save sheet', () {
    testWidgets('says what the backup holds and that the passphrase is lost '
        'for good', (tester) async {
      await pump(tester, (c, r) => exportVaultBackup(c, r));
      await tester.tap(find.text('go'));
      await tester.pumpAndSettle();
      expect(find.text(backupRecoverCopy), findsOneWidget);
      expect(find.text(backupSnippetsCopy), findsOneWidget);
      expect(find.text(backupNeverCopy), findsOneWidget);
      final fields = tester.widgetList<TextField>(find.byType(TextField));
      expect(fields, hasLength(2));
      expect(fields.every((f) => f.obscureText), isTrue);
    });

    testWidgets('refuses short, weak and mismatched passphrases', (tester) async {
      await pump(tester, (c, r) => exportVaultBackup(c, r));
      await tester.tap(find.text('go'));
      await tester.pumpAndSettle();

      await typeExport(tester, 'short', 'short');
      expect(find.text('Too short: use at least 12 characters'), findsOneWidget);
      await tester.tap(find.text('Save as…'));
      await tester.pump();
      expect(find.text('Use at least 12 characters.'), findsOneWidget);

      await typeExport(tester, 'aaaaaaaaaaaa', 'aaaaaaaaaaaa');
      await tester.tap(find.text('Save as…'));
      await tester.pump();
      expect(
        find.text('Too easy to guess. Add words or mix in numbers and symbols.'),
        findsOneWidget,
      );

      await typeExport(tester, _good, '${_good}x');
      expect(find.text('Strong'), findsOneWidget);
      await tester.tap(find.text('Save as…'));
      await tester.pump();
      expect(find.text("The passphrases don't match."), findsOneWidget);
      expect(files.saved, isNull);
    });
  });

  testWidgets('save, then open: preview, merge, done', (tester) async {
    await hosts.upsertSnippet(
      const Snippet(id: 'snip-1', name: 'disk', template: 'df -h'),
    );
    await hosts.insert(alias: 'web', address: '192.0.2.10', port: 22, username: 'ops');

    await pump(tester, (c, r) => exportVaultBackup(c, r));
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    await typeExport(tester, _good, _good);
    await tester.tap(find.text('Save as…'));
    await settle(tester);
    expect(find.text('Backup saved.'), findsOneWidget);
    expect(files.savedName, matches(RegExp(r'^kelola-backup-\d{8}\.kelola$')));
    final blob = utf8.decode(files.saved!);
    expect(blob, isNot(contains('df -h')), reason: 'sealed, not plain');

    // A fresh phone opens it.
    await db.close();
    db = KelolaDatabase.memory();
    hosts = HostRepository(db);
    files.toOpen = utf8.encode(blob);
    await pump(tester, (c, r) => importVaultBackupFile(c, r));
    await tester.pumpAndSettle();
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.obscureText, isTrue);
    await tester.enterText(find.byType(TextField), _good);
    await tester.tap(find.text('Continue'));
    await settle(tester);

    expect(find.text('Backup preview'), findsOneWidget);
    expect(find.textContaining('1 host ·'), findsOneWidget);
    expect(find.textContaining('1 snippet'), findsWidgets);
    expect(find.textContaining('UTC · '), findsOneWidget);
    expect(find.text('Merge'), findsOneWidget);
    expect(find.text('Replace'), findsOneWidget);
    await tester.tap(find.text('Merge'));
    await settle(tester);
    expect(find.text('Backup merged.'), findsOneWidget);
    expect((await hosts.list()).single.alias, 'web');
    expect(
      (await hosts.listSnippets()).singleWhere((s) => s.id == 'snip-1').template,
      'df -h',
    );
    expect(signer.presence, 0, reason: 'merge is not destructive');
  });

  testWidgets('a wrong passphrase says so and changes nothing', (tester) async {
    final sealed = await tester.runAsync(() => _sealed(_good));
    files.toOpen = utf8.encode(sealed!);
    await pump(tester, (c, r) => importVaultBackupFile(c, r));
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'wrong passphrase here');
    await tester.tap(find.text('Continue'));
    await settle(tester);
    expect(find.text('Wrong passphrase, or the file was changed.'), findsOneWidget);
    expect(find.text('Backup preview'), findsNothing);
  });

  testWidgets('a newer backup asks for an update', (tester) async {
    final sealed = await tester.runAsync(() => _sealed(_good));
    final header = Map<String, Object?>.from(jsonDecode(sealed!) as Map)
      ..['vaultSchemaVersion'] = kVaultSchemaVersion + 1;
    files.toOpen = utf8.encode(jsonEncode(header));
    await pump(tester, (c, r) => importVaultBackupFile(c, r));
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), _good);
    await tester.tap(find.text('Continue'));
    await settle(tester);
    expect(find.text('Update Kelola to open this backup.'), findsOneWidget);
  });

  testWidgets('a file that is not a backup says it is damaged', (tester) async {
    files.toOpen = utf8.encode('{"vaultSchemaVersion":1,"salt":');
    await pump(tester, (c, r) => importVaultBackupFile(c, r));
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), _good);
    await tester.tap(find.text('Continue'));
    await settle(tester);
    expect(
      find.text('This file is not a Kelola backup, or it is damaged.'),
      findsOneWidget,
    );
  });

  testWidgets('replace needs the typed word and a fresh presence prompt',
      (tester) async {
    await hosts.insert(alias: 'extra', address: '10.0.0.9', port: 22, username: 'ops');
    final sealed = await tester.runAsync(() => _sealed(_good));
    files.toOpen = utf8.encode(sealed!);
    await pump(tester, (c, r) => importVaultBackupFile(c, r));
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), _good);
    await tester.tap(find.text('Continue'));
    await settle(tester);
    expect(find.textContaining('1 removed'), findsOneWidget);
    await tester.tap(find.text('Replace'));
    await tester.pumpAndSettle();
    expect(find.text('Replace with this backup?'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'replace');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm').last);
    await settle(tester);
    expect(signer.presence, 1);
    expect(find.text('This phone now matches the backup.'), findsOneWidget);
    expect((await hosts.list()).map((h) => h.alias), ['from-backup']);
  });

  testWidgets('replace stops when presence is refused', (tester) async {
    signer.refuse = true;
    await hosts.insert(alias: 'extra', address: '10.0.0.9', port: 22, username: 'ops');
    final sealed = await tester.runAsync(() => _sealed(_good));
    files.toOpen = utf8.encode(sealed!);
    await pump(tester, (c, r) => importVaultBackupFile(c, r));
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), _good);
    await tester.tap(find.text('Continue'));
    await settle(tester);
    await tester.tap(find.text('Replace'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'replace');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm').last);
    await settle(tester);
    expect(find.text('Not confirmed. Nothing changed.'), findsOneWidget);
    expect((await hosts.list()).map((h) => h.alias), ['extra']);
  });

  testWidgets('preview names pin conflicts and another phone', (tester) async {
    final merge = VaultImportPlan(
      mode: VaultImportMode.merge,
      added: const [],
      updated: const [],
      deletes: const [],
      pinConflicts: const [VaultPinConflict(hostId: 'h', alias: 'db-01')],
      matchedHosts: 2,
      skippedSnippets: 1,
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: buildKelolaDarkTheme(),
        home: Scaffold(
          body: BackupPreviewSheet(
            info: const VaultBackupInfo(
              exportedAt: null,
              appVersion: null,
              exporterKeyFingerprint: 'SHA256:other',
              counts: {VaultRecordKind.host: 2},
            ),
            merge: merge,
            replace: merge,
            localKeyFingerprint: 'SHA256:mine',
          ),
        ),
      ),
    );
    expect(find.text('unknown · version unknown'), findsOneWidget);
    expect(find.text(backupOtherPhoneCopy), findsOneWidget);
    expect(find.textContaining('db-01'), findsOneWidget);
    expect(find.textContaining('2 hosts match'), findsOneWidget);
    expect(find.textContaining('1 snippet is already here'), findsOneWidget);
  });
}

/// A small backup with one host, sealed with test KDF params.
Future<String> _sealed(String passphrase) {
  return sealVault(
    VaultPlaintext(
      deviceId: 'other',
      includeSecrets: false,
      records: [
        VaultRecord(
          id: 'backup-host',
          kind: VaultRecordKind.host,
          updatedAt: DateTime.utc(2026, 12, 1),
          deviceId: 'other',
          payload: const {
            'alias': 'from-backup',
            'address': '203.0.113.5',
            'port': 22,
            'username': 'ops',
          },
        ),
      ],
    ),
    passphrase,
    params: VaultKdfParams.test,
  );
}
