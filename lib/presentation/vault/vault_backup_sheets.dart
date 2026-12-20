import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kelola/app_version.dart';
import 'package:kelola/data/vault/vault_backup_file.dart';
import 'package:kelola/design/kelola_components.dart';
import 'package:kelola/design/kelola_theme.dart';
import 'package:kelola/domain/vault/passphrase_strength.dart';
import 'package:kelola/domain/vault/vault.dart';
import 'package:kelola/domain/vault/vault_backup.dart';
import 'package:kelola/domain/vault/vault_crypto.dart';
import 'package:kelola/presentation/destructive_auth.dart';
import 'package:kelola/providers.dart';

/// M60.3: the encrypted backup file. Free on every build; the file goes only
/// where the user saves it.

const backupRecoverCopy =
    "Kelola can't recover this passphrase. Without it, this backup can't be opened.";
const backupSnippetsCopy = 'Snippet bodies are included in the backup.';
const backupNeverCopy =
    'Env var values, API keys and private keys are never included.';
const backupOtherPhoneCopy =
    "Made on another phone. Each host still needs this phone's key enrolled.";

String backupAppVersionLabel() =>
    '$kelolaAppVersion · build $kelolaVersionCode';

void _snack(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

Future<T?> _sheet<T>(BuildContext context, Widget child) {
  final c = context.kc;
  return showModalBottomSheet<T>(
    context: context,
    backgroundColor: c.surface,
    isScrollControlled: true,
    shape: RoundedRectangleBorder(
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(KelolaRadii.lg),
      ),
      side: BorderSide(color: c.line),
    ),
    builder: (_) => KelolaSheet(child: child),
  );
}

/// Save backup file: passphrase (twice) → seal → system "Save as".
Future<void> exportVaultBackup(BuildContext context, WidgetRef ref) async {
  final passphrase = await _sheet<String>(
    context,
    const BackupPassphraseSheet(confirm: true),
  );
  if (passphrase == null || !context.mounted) {
    return;
  }
  final now = DateTime.now();
  final blob = await ref.read(vaultControllerProvider).exportBackupFile(
        passphrase,
        appVersion: backupAppVersionLabel(),
        now: now,
      );
  final saved = await ref.read(backupFileIoProvider).save(
        fileName: backupFileName(now),
        bytes: utf8.encode(blob),
      );
  if (context.mounted) {
    _snack(context, saved ? 'Backup saved.' : 'Backup not saved.');
  }
}

/// Open backup file: system open dialog → passphrase → preview.
Future<void> importVaultBackupFile(BuildContext context, WidgetRef ref) async {
  final List<int>? bytes;
  try {
    bytes = await ref.read(backupFileIoProvider).open();
  } on BackupFileTooLarge {
    if (context.mounted) {
      _snack(context, 'This file is too large to be a Kelola backup.');
    }
    return;
  }
  if (bytes == null || !context.mounted) {
    return;
  }
  final String blob;
  try {
    blob = utf8.decode(bytes);
  } on FormatException {
    _snack(context, vaultOpenErrorCopy(VaultFileDamaged('not text')));
    return;
  }
  await importVaultBackupText(context, ref, blob);
}

/// Opens [blob] with a passphrase, then shows the preview.
Future<void> importVaultBackupText(
  BuildContext context,
  WidgetRef ref,
  String blob,
) async {
  final passphrase = await _sheet<String>(
    context,
    const BackupPassphraseSheet(confirm: false),
  );
  if (passphrase == null || !context.mounted) {
    return;
  }
  final vault = ref.read(vaultControllerProvider);
  final VaultPlaintext backup;
  try {
    backup = await vault.openBackup(blob.trim(), passphrase);
  } catch (e) {
    if (context.mounted) {
      _snack(context, vaultOpenErrorCopy(e));
    }
    return;
  }
  final merge = await vault.planBackupImport(backup, VaultImportMode.merge);
  final replace = await vault.planBackupImport(backup, VaultImportMode.replace);
  final localKey = await vault.keyFingerprint();
  if (!context.mounted) {
    return;
  }
  final chosen = await _sheet<VaultImportMode>(
    context,
    BackupPreviewSheet(
      info: vaultBackupInfo(backup),
      merge: merge,
      replace: replace,
      localKeyFingerprint: localKey,
    ),
  );
  if (chosen == null || !context.mounted) {
    return;
  }
  if (chosen == VaultImportMode.replace) {
    var confirmed = false;
    await showModalBottomSheet<void>(
      context: context,
      isDismissible: false,
      enableDrag: false,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => KelolaSheet(
        child: DestructiveConfirmSheet(
          title: 'Replace with this backup?',
          consequence: replaceConsequence(replace),
          warning: 'Type replace to confirm.',
          confirmToken: 'replace',
          onConfirmed: () => confirmed = true,
        ),
      ),
    );
    if (!confirmed || !context.mounted) {
      return;
    }
    try {
      await requireDestructivePresence(
        ref.read(hardwareSignerProvider),
        risk: RiskLevel.destructive,
        reason: 'Replace with backup',
      );
    } catch (_) {
      if (context.mounted) {
        _snack(context, 'Not confirmed. Nothing changed.');
      }
      return;
    }
  }
  await vault.applyBackupImport(
    chosen == VaultImportMode.merge ? merge : replace,
  );
  if (context.mounted) {
    _snack(
      context,
      chosen == VaultImportMode.merge
          ? 'Backup merged.'
          : 'This phone now matches the backup.',
    );
  }
}

String replaceConsequence(VaultImportPlan plan) {
  final removed = plan.deletes.length;
  return 'Records in the backup overwrite this phone\'s. '
      '${removed == 0 ? 'Nothing here is missing from the backup, so nothing is removed.' : '$removed ${removed == 1 ? 'item' : 'items'} on this phone that the backup lacks will be removed.'} '
      "Host-key pins on this phone are kept.";
}

/// Passphrase entry. With [confirm], the export rules apply: 12 characters,
/// not weak, typed twice, plus what the backup holds.
class BackupPassphraseSheet extends StatefulWidget {
  const BackupPassphraseSheet({super.key, required this.confirm});

  final bool confirm;

  @override
  State<BackupPassphraseSheet> createState() => _BackupPassphraseSheetState();
}

class _BackupPassphraseSheetState extends State<BackupPassphraseSheet> {
  final _passphrase = TextEditingController();
  final _again = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _passphrase.dispose();
    _again.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _passphrase.text;
    if (widget.confirm) {
      final error = backupPassphraseError(text, _again.text);
      if (error != null) {
        setState(() => _error = error);
        return;
      }
    } else if (text.isEmpty) {
      setState(() => _error = 'Enter the backup passphrase.');
      return;
    }
    Navigator.of(context).pop(text);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.kc;
    final strength = passphraseStrength(_passphrase.text);
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 16, 14, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.confirm ? 'Save backup file' : 'Open backup file',
              style: KelolaType.display(color: c.text, size: 16),
            ),
            const SizedBox(height: 10),
            KelolaInput(
              key: const Key('backup-passphrase'),
              label: 'passphrase',
              controller: _passphrase,
              obscure: true,
              onChanged: (_) => setState(() => _error = null),
              error: widget.confirm ? null : _error,
            ),
            if (widget.confirm) ...[
              const SizedBox(height: 6),
              Text(
                passphraseStrengthLabel(strength),
                key: const Key('backup-strength'),
                style: KelolaType.body(
                  color: strength == PassphraseStrength.strong ||
                          strength == PassphraseStrength.fair
                      ? c.muted
                      : c.amber,
                  size: 12,
                ),
              ),
              const SizedBox(height: 10),
              KelolaInput(
                key: const Key('backup-passphrase-again'),
                label: 'passphrase again',
                controller: _again,
                obscure: true,
                onChanged: (_) => setState(() => _error = null),
                error: _error,
              ),
              const SizedBox(height: 12),
              Text(
                backupRecoverCopy,
                style: KelolaType.body(color: c.text, size: 13),
              ),
              const SizedBox(height: 6),
              Text(
                backupSnippetsCopy,
                style: KelolaType.body(color: c.muted, size: 13),
              ),
              const SizedBox(height: 4),
              Text(
                backupNeverCopy,
                style: KelolaType.body(color: c.muted, size: 13),
              ),
            ],
            const SizedBox(height: 12),
            ServiceRow(
              risk: RiskLevel.read,
              name: widget.confirm ? 'Save as…' : 'Continue',
              meta: 'passphrase not stored',
              onTap: _submit,
            ),
          ],
        ),
      ),
    );
  }
}

/// What the backup holds and what each choice would change. Pops the chosen
/// [VaultImportMode].
class BackupPreviewSheet extends StatelessWidget {
  const BackupPreviewSheet({
    super.key,
    required this.info,
    required this.merge,
    required this.replace,
    required this.localKeyFingerprint,
  });

  final VaultBackupInfo info;
  final VaultImportPlan merge;
  final VaultImportPlan replace;
  final String? localKeyFingerprint;

  static String countsLine(Map<VaultRecordKind, int> counts) {
    String n(VaultRecordKind kind, String one, String many) {
      final v = counts[kind] ?? 0;
      return '$v ${v == 1 ? one : many}';
    }

    return [
      n(VaultRecordKind.host, 'host', 'hosts'),
      n(VaultRecordKind.hostKey, 'host key', 'host keys'),
      n(VaultRecordKind.snippet, 'snippet', 'snippets'),
      n(VaultRecordKind.tunnel, 'tunnel', 'tunnels'),
      n(VaultRecordKind.hostTag, 'tag', 'tags'),
      n(VaultRecordKind.env, 'env var', 'env vars'),
    ].join(' · ');
  }

  static String exportedLine(VaultBackupInfo info) {
    final at = info.exportedAt;
    final date = at == null
        ? 'unknown'
        : '${at.year}-${at.month.toString().padLeft(2, '0')}-'
            '${at.day.toString().padLeft(2, '0')} '
            '${at.hour.toString().padLeft(2, '0')}:'
            '${at.minute.toString().padLeft(2, '0')} UTC';
    return '$date · ${info.appVersion ?? 'version unknown'}';
  }

  static String changesMeta(VaultImportPlan plan) {
    final parts = [
      '${plan.added.length} new',
      '${plan.updated.length} updated',
      if (plan.mode == VaultImportMode.replace) '${plan.deletes.length} removed',
    ];
    return parts.join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final c = context.kc;
    final otherPhone = info.exporterKeyFingerprint != null &&
        info.exporterKeyFingerprint != localKeyFingerprint;
    final conflicts = merge.pinConflicts;
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 16, 14, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Backup preview',
              style: KelolaType.display(color: c.text, size: 16),
            ),
            const SizedBox(height: 8),
            Text('exported', style: KelolaType.body(color: c.muted, size: 12)),
            Text(
              exportedLine(info),
              style: KelolaType.mono(color: c.text, size: 12),
            ),
            const SizedBox(height: 8),
            Text(
              countsLine(info.counts),
              style: KelolaType.body(color: c.text, size: 13),
            ),
            if (otherPhone) ...[
              const SizedBox(height: 8),
              Text(
                backupOtherPhoneCopy,
                style: KelolaType.body(color: c.amber, size: 13),
              ),
            ],
            if (merge.matchedHosts > 0) ...[
              const SizedBox(height: 8),
              Text(
                '${merge.matchedHosts} ${merge.matchedHosts == 1 ? 'host matches one' : 'hosts match ones'} '
                'already here by address and user.',
                style: KelolaType.body(color: c.muted, size: 13),
              ),
            ],
            if (merge.skippedSnippets > 0) ...[
              const SizedBox(height: 4),
              Text(
                '${merge.skippedSnippets} ${merge.skippedSnippets == 1 ? 'snippet is' : 'snippets are'} '
                'already here and will be skipped.',
                style: KelolaType.body(color: c.muted, size: 13),
              ),
            ],
            if (conflicts.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'The backup has a different host key for '
                '${conflicts.map((e) => e.alias).join(', ')}. '
                "This phone's pinned key is kept.",
                key: const Key('backup-pin-conflicts'),
                style: KelolaType.body(color: c.amber, size: 13),
              ),
            ],
            const SizedBox(height: 12),
            ServiceRow(
              risk: RiskLevel.mutate,
              name: 'Merge',
              meta: changesMeta(merge),
              onTap: () => Navigator.of(context).pop(VaultImportMode.merge),
            ),
            const SizedBox(height: 6),
            ServiceRow(
              risk: RiskLevel.destructive,
              name: 'Replace',
              meta: changesMeta(replace),
              onTap: () => Navigator.of(context).pop(VaultImportMode.replace),
            ),
          ],
        ),
      ),
    );
  }
}
