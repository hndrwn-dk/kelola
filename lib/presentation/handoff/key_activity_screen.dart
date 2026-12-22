import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kelola/data/db/database.dart';
import 'package:kelola/design/kelola_components.dart';
import 'package:kelola/design/kelola_theme.dart';
import 'package:kelola/presentation/widgets/kelola_chrome.dart';
import 'package:kelola/providers.dart';

class _Activity {
  const _Activity(this.rows, this.hostNames);
  final List<HandoffEventRow> rows;
  final Map<String, String> hostNames;
}

final _keyActivityProvider = FutureProvider.autoDispose<_Activity>((ref) async {
  final rows = await ref.read(handoffEventLogProvider).list();
  final hosts = await ref.read(hostRepositoryProvider).list();
  return _Activity(rows, {for (final h in hosts) h.id: h.alias});
});

/// Settings → Security → Key activity: the local `handoff_events` log,
/// newest first. Read-only: there is no delete or clear.
class KeyActivityScreen extends ConsumerWidget {
  const KeyActivityScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.kc;
    final async = ref.watch(_keyActivityProvider);
    return KelolaPage(
      title: 'Key activity',
      body: async.when(
        loading: () => const SizedBox.shrink(),
        error: (_, _) => Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            'Could not read key activity.',
            style: KelolaType.body(color: c.muted, size: 13),
          ),
        ),
        data: (a) {
          if (a.rows.isEmpty) {
            return Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'No key activity yet.',
                style: KelolaType.body(color: c.muted, size: 13),
              ),
            );
          }
          return ListView.separated(
            padding: kelolaScrollPadding(
              context,
              left: 16,
              top: 12,
              right: 16,
            ),
            itemCount: a.rows.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (_, i) => _EventRow(
              row: a.rows[i],
              hostName: a.rows[i].hostId == null
                  ? null
                  : (a.hostNames[a.rows[i].hostId] ?? 'removed host'),
            ),
          );
        },
      ),
    );
  }
}

String _stamp(DateTime t) {
  final u = t.toUtc();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${u.year}-${two(u.month)}-${two(u.day)} '
      '${two(u.hour)}:${two(u.minute)}:${two(u.second)} UTC';
}

class _EventRow extends StatelessWidget {
  const _EventRow({required this.row, required this.hostName});

  final HandoffEventRow row;
  final String? hostName;

  @override
  Widget build(BuildContext context) {
    final c = context.kc;
    final role = row.role == 'old' ? 'Old phone' : 'New phone';
    final excerpt = row.errorExcerpt;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(KelolaRadii.md),
        border: Border.all(color: c.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _stamp(row.timestampUtc),
            style: KelolaType.mono(color: c.muted, size: 11),
          ),
          const SizedBox(height: 4),
          Text(
            '$role · ${row.action} · ${row.result}',
            style: KelolaType.body(color: c.text, size: 13),
          ),
          const SizedBox(height: 4),
          Text(
            row.peerLabel,
            style: KelolaType.mono(color: c.text, size: 12),
          ),
          Text(
            row.peerKeyFp,
            style: KelolaType.mono(color: c.muted, size: 11),
          ),
          if (hostName != null) ...[
            const SizedBox(height: 4),
            Text(
              'Host: $hostName',
              style: KelolaType.body(color: c.muted, size: 12),
            ),
          ],
          if (excerpt != null) ...[
            const SizedBox(height: 4),
            Text(
              excerpt,
              style: KelolaType.mono(color: c.muted, size: 11),
            ),
          ],
        ],
      ),
    );
  }
}
