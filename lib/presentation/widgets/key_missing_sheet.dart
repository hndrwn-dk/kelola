import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kelola/data/ssh/ssh_error_text.dart';
import 'package:kelola/design/kelola_components.dart';
import 'package:kelola/design/kelola_theme.dart';
import 'package:kelola/domain/exceptions.dart';
import 'package:kelola/domain/hosts/host.dart';
import 'package:kelola/presentation/enrollment/password_key_install_flow.dart';
import 'package:kelola/presentation/handoff_routes.dart';
import 'package:kelola/presentation/screens/enrollment_screen.dart';
import 'package:kelola/providers.dart';

/// Host list badge label (M60.1). Rendered upper-case by [ModePill].
const keyMissingBadgeLabel = 'Key not on this device';

/// Host list badge label (M60.2): the host last accepted another phone's key.
const trustsAnotherKeyBadgeLabel = 'Trusts another key';

const _setUpFromOldPhoneLabel = 'Set up from my old phone';

/// The handoff entry is Android-only in M60.2 (plan deviation 15).
bool get _handoffAvailable => defaultTargetPlatform == TargetPlatform.android;

enum _SheetChoice { primary, handoff }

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
  final choice = await showModalBottomSheet<_SheetChoice>(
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
              Text(switch (reason) {
                KeyMissingReason.missing =>
                  'The key ${host.alias} trusts is not on this phone. '
                      'Kelola will not try to sign in until a key is enrolled.',
                KeyMissingReason.invalidated =>
                  'This phone changed its fingerprints or face data, so the '
                      'old key can no longer sign. Kelola will not try to '
                      'sign in until a key is enrolled.',
              }, style: KelolaType.body(color: c.muted, size: 13)),
              const SizedBox(height: 16),
              KelolaPrimaryButton(
                label: 'Enroll a new key',
                onTap: () => Navigator.of(ctx).pop(_SheetChoice.primary),
              ),
              ..._handoffAction(ctx),
            ],
          ),
        ),
      );
    },
  );
  if (choice == null || !context.mounted) {
    return;
  }
  switch (choice) {
    case _SheetChoice.primary:
      await _enrollNewKey(context, ref, host);
    case _SheetChoice.handoff:
      await Navigator.of(context).pushNamed(newPhoneHandoffRoute);
  }
}

/// Why the "Trusts another key" badge is there (M60.2): the host last
/// accepted a key that is not this phone's, for example the old phone's.
///
/// Non-blocking: the host may also hold this phone's key, and the next
/// successful sign-in clears the badge.
Future<void> showTrustsAnotherKeySheet(
  BuildContext context,
  WidgetRef ref, {
  required Host host,
}) async {
  final choice = await showModalBottomSheet<_SheetChoice>(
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
                trustsAnotherKeyBadgeLabel,
                style: KelolaType.display(color: c.text, size: 16),
              ),
              const SizedBox(height: 8),
              Text(
                'The last time Kelola signed in to ${host.alias}, it used '
                'another key, not the one on this phone. Add this phone\'s '
                'key, or move it over from your old phone.',
                style: KelolaType.body(color: c.muted, size: 13),
              ),
              if (host.trustedKeyFp != null) ...[
                const SizedBox(height: 12),
                Text(
                  host.trustedKeyFp!,
                  style: KelolaType.mono(color: c.muted, size: 11),
                ),
              ],
              const SizedBox(height: 16),
              KelolaPrimaryButton(
                label: "Add this phone's key",
                onTap: () => Navigator.of(ctx).pop(_SheetChoice.primary),
              ),
              ..._handoffAction(ctx),
            ],
          ),
        ),
      );
    },
  );
  if (choice == null || !context.mounted) {
    return;
  }
  switch (choice) {
    case _SheetChoice.primary:
      try {
        await runPasswordKeyInstallFlow(
          context: context,
          ref: ref,
          hostId: host.id,
        );
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(describeSshError(e))));
        }
      }
    case _SheetChoice.handoff:
      await Navigator.of(context).pushNamed(newPhoneHandoffRoute);
  }
}

/// The M60.2 second action, shared by both key sheets.
List<Widget> _handoffAction(BuildContext ctx) {
  if (!_handoffAvailable) {
    return const [];
  }
  return [
    const SizedBox(height: 8),
    SizedBox(
      width: double.infinity,
      child: OutlinedButton(
        onPressed: () => Navigator.of(ctx).pop(_SheetChoice.handoff),
        child: const Text(_setUpFromOldPhoneLabel),
      ),
    ),
  ];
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
