import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kelola/design/kelola_components.dart';
import 'package:kelola/design/kelola_theme.dart';
import 'package:kelola/domain/exceptions.dart';
import 'package:kelola/domain/hosts/host.dart';
import 'package:kelola/presentation/screens/enrollment_screen.dart';
import 'package:kelola/providers.dart';

/// Host list badge label (M60.1). Rendered upper-case by [ModePill].
const keyMissingBadgeLabel = 'Key not on this device';

/// Why the badge is there, and its one action: Enroll a new key.
///
/// Non-blocking: the host row still opens; the pool refuses SSH for it until
/// a key is enrolled, so nothing reaches the host.
Future<void> showKeyMissingSheet(
  BuildContext context,
  WidgetRef ref, {
  required Host host,
  required KeyMissingReason reason,
}) async {
  final enroll = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      final c = ctx.kc;
      return KelolaSheet(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 24, 14, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                KeyMissingFailure.copyFor(reason),
                style: KelolaType.display(color: c.text, size: 16),
              ),
              const SizedBox(height: 8),
              Text(
                switch (reason) {
                  KeyMissingReason.missing =>
                    'The key ${host.alias} trusts is not on this phone. '
                        'Kelola will not try to sign in until a key is enrolled.',
                  KeyMissingReason.invalidated =>
                    'This phone changed its fingerprints or face data, so the '
                        'old key can no longer sign. Kelola will not try to '
                        'sign in until a key is enrolled.',
                },
                style: KelolaType.body(color: c.muted, size: 13),
              ),
              const SizedBox(height: 16),
              KelolaPrimaryButton(
                label: 'Enroll a new key',
                onTap: () => Navigator.of(ctx).pop(true),
              ),
              // M60.2 hook: "Set up from my old phone" goes here, as a second
              // action below Enroll a new key. Not built in M60.1.
            ],
          ),
        ),
      );
    },
  );
  if (enroll != true || !context.mounted) {
    return;
  }
  await _enrollNewKey(context, ref, host);
}

Future<void> _enrollNewKey(
  BuildContext context,
  WidgetRef ref,
  Host host,
) async {
  try {
    await ref.read(enrollmentProvider.notifier).regenerateKey();
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Could not make a new key.'),
          action: SnackBarAction(
            label: 'Retry',
            onPressed: () => _enrollNewKey(context, ref, host),
          ),
        ),
      );
    }
    return;
  }
  if (!context.mounted) {
    return;
  }
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => EnrollmentScreen(hostId: host.id, hostAlias: host.alias),
    ),
  );
}
