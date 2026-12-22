import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kelola/design/kelola_components.dart';
import 'package:kelola/design/kelola_theme.dart';
import 'package:kelola/domain/handoff/handoff_payload.dart';
import 'package:kelola/domain/hosts/host.dart';
import 'package:kelola/presentation/destructive_auth.dart';
import 'package:kelola/presentation/handoff/handoff_controller.dart';
import 'package:kelola/presentation/handoff/handoff_rollout_screen.dart';
import 'package:kelola/presentation/handoff/old_phone_handoff.dart';
import 'package:kelola/presentation/widgets/kelola_chrome.dart';
import 'package:kelola/providers.dart';

/// Exact summary copy (spec §3.6).
String handoffSummaryText(String label, String fingerprint, int count) =>
    'Add key for $label ($fingerprint) to $count '
    '${count == 1 ? 'host' : 'hosts'}';

/// M60.2 old phone, steps 8 and 9: pick hosts, name this phone, confirm
/// presence. Opens only with a run whose codes were confirmed.
class HandoffHostSelectScreen extends ConsumerStatefulWidget {
  const HandoffHostSelectScreen({
    super.key,
    required this.run,
    required this.ownBlob,
  });

  final OldPhoneHandoff run;
  final Uint8List ownBlob;

  @override
  ConsumerState<HandoffHostSelectScreen> createState() =>
      _HandoffHostSelectScreenState();
}

class _HandoffHostSelectScreenState
    extends ConsumerState<HandoffHostSelectScreen> {
  ScannedHandoff? _scanned;
  Set<String>? _selected;
  String? _group;

  @override
  void initState() {
    super.initState();
    try {
      _scanned = widget.run.requireConfirmed();
    } on StateError {
      _scanned = null;
    }
  }

  void _toggle(Host host, Map<String, Host> byId, Set<String> enabled) {
    setState(() {
      final sel = _selected!;
      if (sel.remove(host.id)) {
        return;
      }
      sel.add(host.id);
      // The new phone reaches this host through its jump hosts, so they
      // need the key too.
      for (final jump in jumpChainOf(host, byId)) {
        if (enabled.contains(jump.id)) {
          sel.add(jump.id);
        }
      }
    });
  }

  Future<void> _continue(List<Host> hosts) async {
    final s = _scanned!;
    final picked = [
      for (final h in hosts)
        if (_selected!.contains(h.id)) h,
    ];
    final defaultLabel = await ref.read(deviceLabelSourceProvider).load();
    if (!mounted) {
      return;
    }
    final c = context.kc;
    final oldLabel = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: c.surface,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(KelolaRadii.lg),
        ),
        side: BorderSide(color: c.line),
      ),
      builder: (_) => KelolaSheet(
        child: _SummarySheet(
          newLabel: s.label,
          fingerprint: s.fingerprint,
          count: picked.length,
          defaultOldLabel: defaultLabel,
        ),
      ),
    );
    if (oldLabel == null || !mounted) {
      return;
    }
    try {
      await requireDestructivePresence(
        ref.read(hardwareSignerProvider),
        risk: RiskLevel.destructive,
        reason: 'Add the new phone\'s key to your hosts',
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Not confirmed. Nothing was sent.')),
        );
      }
      return;
    }
    if (!mounted) {
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => HandoffRolloutScreen(
          run: widget.run,
          hosts: picked,
          ownBlob: widget.ownBlob,
          oldLabel: oldLabel,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.kc;
    final s = _scanned;
    if (s == null) {
      return KelolaPage(
        title: 'Choose hosts',
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: KelolaError(
            message: 'Check the code with the new phone first.',
          ),
        ),
      );
    }
    final hostsAsync = ref.watch(hostsProvider);
    final missingAsync = ref.watch(orphanedKeysProvider);
    final hosts = hostsAsync.valueOrNull;
    final missing = missingAsync.valueOrNull;
    if (hosts == null || missing == null) {
      return KelolaPage(
        title: 'Choose hosts',
        busy: true,
        body: const SizedBox.shrink(),
      );
    }
    final byId = {for (final h in hosts) h.id: h};
    final enabled = defaultHandoffSelection(hosts, missing: missing);
    _selected ??= {...enabled};
    final selected = _selected!..retainAll(enabled);
    final groups = <String, int>{};
    for (final h in hosts) {
      for (final t in h.tags) {
        groups[t] = (groups[t] ?? 0) + 1;
      }
    }
    final groupNames = groups.keys.toList()..sort();
    if (_group != null && !groups.containsKey(_group)) {
      _group = null;
    }
    final shown = [
      for (final h in hosts)
        if (_group == null || h.tags.contains(_group)) h,
    ];
    return KelolaPage(
      title: 'Choose hosts',
      body: ListView(
        padding: kelolaScrollPadding(context, left: 16, top: 12, right: 16),
        children: [
          Text(
            'Add the key for ${s.label}',
            style: KelolaType.display(color: c.text, size: 16),
          ),
          const SizedBox(height: 4),
          SelectableText(
            s.fingerprint,
            style: KelolaType.mono(color: c.muted, size: 11),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${selected.length} of ${hosts.length} selected',
                  style: KelolaType.body(color: c.muted, size: 13),
                ),
              ),
              KelolaTextAction(
                label: 'Select all',
                onPressed: () => setState(() => selected.addAll(enabled)),
              ),
              KelolaTextAction(
                label: 'Select none',
                onPressed: () => setState(selected.clear),
              ),
            ],
          ),
          if (groupNames.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                FilterPill(
                  label: 'All ${hosts.length}',
                  selected: _group == null,
                  onTap: () => setState(() => _group = null),
                ),
                for (final g in groupNames)
                  FilterPill(
                    label: '$g ${groups[g]}',
                    selected: _group == g,
                    onTap: () => setState(() => _group = g),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          if (shown.isEmpty)
            const KelolaEmpty(
              title: 'No hosts',
              body:
                  'Add a host first. Only hosts on this phone can get the '
                  'new key.',
            ),
          for (final h in shown) ...[
            _HostPickRow(
              host: h,
              selected: selected.contains(h.id),
              blocked: handoffHostBlockedReason(
                h,
                missing: missing,
                byId: byId,
              ),
              via: jumpChainOf(h, byId).map((j) => j.alias).join(' → '),
              onTap: () => _toggle(h, byId, enabled),
            ),
            const SizedBox(height: 6),
          ],
          const SizedBox(height: 12),
          KelolaPrimaryButton(
            label: 'Continue',
            onTap: selected.isEmpty ? null : () => _continue(hosts),
          ),
        ],
      ),
    );
  }
}

class _HostPickRow extends StatelessWidget {
  const _HostPickRow({
    required this.host,
    required this.selected,
    required this.blocked,
    required this.via,
    required this.onTap,
  });

  final Host host;
  final bool selected;
  final String? blocked;
  final String via;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.kc;
    final off = blocked != null;
    return Opacity(
      opacity: off ? 0.55 : 1,
      child: ServiceRow(
        key: ValueKey('handoff-host-${host.id}'),
        risk: RiskLevel.read,
        compact: true,
        leading: Icon(
          off
              ? Icons.block
              : selected
              ? Icons.check_box
              : Icons.check_box_outline_blank,
          size: 18,
          color: selected && !off ? c.amber : c.muted,
        ),
        name: host.alias,
        meta: '${host.username}@${host.address}:${host.port}',
        detail: via.isEmpty ? null : 'via $via',
        footer: off
            ? Text(blocked!, style: KelolaType.body(color: c.dim, size: 12))
            : null,
        onTap: off ? null : onTap,
      ),
    );
  }
}

class _SummarySheet extends StatefulWidget {
  const _SummarySheet({
    required this.newLabel,
    required this.fingerprint,
    required this.count,
    required this.defaultOldLabel,
  });

  final String newLabel;
  final String fingerprint;
  final int count;
  final String defaultOldLabel;

  @override
  State<_SummarySheet> createState() => _SummarySheetState();
}

class _SummarySheetState extends State<_SummarySheet> {
  late final TextEditingController _label = TextEditingController(
    text: widget.defaultOldLabel,
  );

  @override
  void dispose() {
    _label.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.kc;
    final strong = KelolaType.display(color: c.text, size: 15);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text.rich(
            TextSpan(
              style: KelolaType.body(color: c.muted, size: 15),
              children: [
                const TextSpan(text: 'Add key for '),
                TextSpan(text: widget.newLabel, style: strong),
                const TextSpan(text: ' ('),
                TextSpan(
                  text: widget.fingerprint,
                  style: KelolaType.mono(color: c.text, size: 12),
                ),
                const TextSpan(text: ') to '),
                TextSpan(
                  text:
                      '${widget.count} '
                      '${widget.count == 1 ? 'host' : 'hosts'}',
                  style: strong,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          KelolaInput(
            label: 'This phone\'s name',
            controller: _label,
            plain: true,
            textInputAction: TextInputAction.done,
          ),
          const SizedBox(height: 6),
          Text(
            'The new phone shows this name when it offers to remove this '
            'phone\'s key later.',
            style: KelolaType.body(color: c.dim, size: 12),
          ),
          const SizedBox(height: 16),
          KelolaPrimaryButton(
            label: 'Continue',
            onTap: () =>
                Navigator.of(context).pop(sanitizeDeviceLabel(_label.text)),
          ),
        ],
      ),
    );
  }
}
