import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kelola/design/kelola_components.dart';
import 'package:kelola/design/kelola_theme.dart';
import 'package:kelola/domain/enrollment/ephemeral_password.dart';
import 'package:kelola/domain/exceptions.dart';
import 'package:kelola/domain/facts/enums.dart';
import 'package:kelola/domain/facts/host_facts.dart';
import 'package:kelola/domain/hosts/host.dart';
import 'package:kelola/domain/k8s/k8s_reader.dart';
import 'package:kelola/domain/k8s/kubectl.dart';
import 'package:kelola/domain/probes/db_lens_probe.dart';
import 'package:kelola/domain/probes/host_facts_probe.dart';
import 'package:kelola/domain/probes/php_fpm_lens_probe.dart';
import 'package:kelola/domain/probes/sudo_flavor_probe.dart';
import 'package:kelola/domain/probes/sudoers_install_probe.dart';
import 'package:kelola/domain/probes/web_lens_probe.dart';
import 'package:kelola/domain/services/php_fpm_lens.dart';
import 'package:kelola/domain/services/service_catalog.dart';
import 'package:kelola/domain/services/service_detection.dart';
import 'package:kelola/domain/services/web_lens.dart';
import 'package:kelola/presentation/screens/db_lens_screen.dart'
    show dbReadGrant;
import 'package:kelola/presentation/screens/php_fpm_lens_screen.dart'
    show phpFpmReadGrant;
import 'package:kelola/presentation/screens/web_lens_screen.dart';
import 'package:kelola/domain/sudo/kelola_sudo_files.dart';
import 'package:kelola/domain/sudo/kelola_sudoers_spec.dart';
import 'package:kelola/domain/sudo/web_sudoers_grant.dart';
import 'package:kelola/domain/sudo/sudo_flavor.dart';
import 'package:kelola/domain/sudo/sudoers_install_script.dart';
import 'package:kelola/domain/sudo_hint.dart';
import 'package:kelola/presentation/enrollment/password_key_install_flow.dart';
import 'package:kelola/presentation/host_session.dart';
import 'package:kelola/presentation/widgets/k8s_reader_flow.dart';
import 'package:kelola/providers.dart';

const _sudoPasswordTitle = 'Sudo password';
const _sudoPasswordBody =
    'Enter your sudo password for this host. Kelola uses it once and does not store it.';

String kelolaSudoersGroupLabel(KelolaSudoersGroup g) {
  return switch (g) {
    KelolaSudoersGroup.packages => 'Packages',
    KelolaSudoersGroup.firewall => 'Firewall',
    KelolaSudoersGroup.hostPower => 'Host power',
    KelolaSudoersGroup.services => 'Services',
    KelolaSudoersGroup.processes => 'Processes',
    KelolaSudoersGroup.containers => 'Containers',
    KelolaSudoersGroup.caches => 'Flush caches',
    KelolaSudoersGroup.logs => 'Logs',
  };
}

String kelolaSudoersGroupsLabel(Set<KelolaSudoersGroup> groups) {
  return KelolaSudoersGroup.values
      .where(groups.contains)
      .map(kelolaSudoersGroupLabel)
      .join(', ');
}

/// Guided install of [kelolaSudoersPath]. Returns true on verified install.
///
/// Always installs the full set available for [facts] (Packages, Firewall,
/// Host power, Flush caches, Services, Processes, Containers and Logs when
/// present). No per-group picker. In the same tap, with the same password:
/// the lens read lines (web M52c; PHP-FPM and, on classic sudo, the
/// databases M53), the login joins `systemd-journal` (M52d), old
/// `kelola-units` lines move into the main file (M52d), and on a `k3s` or
/// `kubectl` host the read-only `kelola-reader` Kubernetes account is set up
/// or its token renewed (M52e).
///
/// [hint] is the failure that led here. A service [hint]'s unit gets exact
/// lines with the STACK services, on every sudo tier (PR #12).
///
/// [gateService] (a web lens's own service, from its Reload hint) only tells
/// the web unit gate which server binary to check ([WebUnitGate]); unlike
/// [webService] it adds no lens read lines.
Future<bool> runEnableKelolaSudoFlow({
  required BuildContext context,
  required WidgetRef ref,
  required Host host,
  HostFacts? facts,
  SudoHintContext? hint,
  DetectedService? webService,
  DetectedService? gateService,
}) async {
  await ref.read(enrollmentProvider.notifier).ensureKey();
  var resolved = facts ?? await ref.read(hostRepositoryProvider).facts(host.id);
  if (resolved == null && context.mounted) {
    resolved = await runHostProbe(
      ref: ref,
      context: context,
      host: host,
      probe: const HostFactsProbe(),
    );
  }
  if (resolved == null || !context.mounted) {
    return false;
  }

  var fileExists = false;
  try {
    fileExists = await runHostProbe(
      ref: ref,
      context: context,
      host: host,
      probe: const SudoersFileExistsProbe(),
      facts: resolved,
    );
  } catch (_) {
    fileExists = false;
  }
  if (!context.mounted) {
    return false;
  }

  SudoFlavor sudo = const UnknownSudo();
  try {
    sudo = await runHostProbe(
      ref: ref,
      context: context,
      host: host,
      probe: const SudoFlavorProbe(),
      facts: resolved,
    );
  } catch (_) {
    sudo = const UnknownSudo();
  }
  if (!context.mounted) {
    return false;
  }

  final cached = await _cachedServices(ref, host);
  if (!context.mounted) {
    return false;
  }
  // Exact lifecycle lines for the STACK services and the unit that asked, on
  // every sudo tier (PR #12: no services regex), in the same file. The old
  // per-action kelola-units grant is folded in and retired.
  final units = <String>[
    if (hint?.kind == SudoHintKind.systemd && hint?.unit != null) hint!.unit!,
    for (final s in [?webService, ...cached])
      if (!s.inContainer && s.unit != null) s.unit!,
  ];
  final groups = defaultKelolaSudoersGroups(resolved, sudo: sudo, units: units);
  // M52e: Kubernetes reads get a read-only ServiceAccount, not a sudo rule.
  final k8sFlavor = kubectlFlavor(resolved);
  final k8sReader = kelolaReaderSupported(k8sFlavor);
  if (groups.isEmpty) {
    return false;
  }
  final login = host.username;
  final retireUnits =
      resolved.init == InitSystem.systemd && isSudoersSafeLogin(login);
  // M52d: journal reads use the systemd-journal group, never a sudo rule.
  final journalGroup =
      resolved.hasJournald &&
      resolved.effectiveJournalAccess != JournalAccess.plain &&
      isSudoersSafeLogin(login);
  // A web server start, restart or reload as root loads the config the
  // config test does, so its unit lines (exact, or folded from kelola-units)
  // get the same host-side check. None for hosts without a web server unit.
  final webUnitGates =
      resolved.init == InitSystem.systemd && isSudoersSafeLogin(login)
      ? webUnitGatesFor(
          services: [?webService, ?gateService, ...cached],
          hintUnit: hint?.kind == SudoHintKind.systemd ? hint?.unit : null,
        )
      : const <WebUnitGate>[];
  // One tap covers the lenses too (M52c, M53): their exact read lines go to
  // kelola-web with the same password, through the same host-side checks.
  final hostLenses = enableLensServices(cached, webService);
  // M53 Decision 2: database lines on classic sudo only, and only for a
  // database with a sudo leg (PostgreSQL).
  final dbClassicOnly =
      sudo is! ClassicSudo &&
      hostLenses.any(
        (s) =>
            descriptorFor(s.id).family == ServiceFamily.database &&
            dbHasSudoLeg(s.id),
      );

  // The exact lens lines the preview shows; anything else the host names
  // later is shown again before it is written.
  final previewed = <ServiceId, List<String>>{
    for (final s in hostLenses)
      s.id:
          _lensGrant(host: host, service: s, facts: resolved, sudo: sudo)
              ?.lines ??
          const [],
  };
  // Web lenses stay even without a first line: their certificate and log
  // lines may follow the read. PHP-FPM's log line needs its `-t` line, and a
  // database line is all or nothing.
  final lensServices = [
    for (final s in hostLenses)
      if (descriptorFor(s.id).family == ServiceFamily.web ||
          previewed[s.id]!.isNotEmpty)
        s,
  ];
  final webLabel = lensServices.isEmpty
      ? ''
      : ' Also adds exact read-only lines for the '
            '${enableLensLabel(lensServices)} to $kelolaWebSudoersPath.';

  final reviewed = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _EnableSudoPreviewSheet(
      user: host.username,
      facts: resolved!,
      groups: groups,
      sudo: sudo,
      fileExists: fileExists,
      units: units,
      retireUnits: retireUnits,
      journalGroup: journalGroup,
      webLines: [for (final s in lensServices) ...?previewed[s.id]],
      dbClassicOnly: dbClassicOnly,
      k8sFlavor: k8sFlavor,
    ),
  );
  if (reviewed != true || !context.mounted) {
    return false;
  }

  final spec = buildKelolaSudoersSpec(
    user: host.username,
    facts: resolved,
    groups: groups,
    sudo: sudo,
    units: units,
  );
  final extrasLabel = [
    if (journalGroup)
      ' Adds $login to the $kelolaJournalGroup group so logs read without '
          'sudo, from the next connection.',
    if (retireUnits)
      ' Moves this login\'s service lines from $kelolaUnitSudoersPath, if '
          'any, into this file.',
    if (webUnitGates.isNotEmpty)
      ' Service lines for ${webUnitGates.map((g) => g.unit).join(' and ')} '
          'are kept only if that server\'s config is root-owned and not '
          'writable by others.',
    if (k8sReader)
      ' Applies the read-only $kelolaReaderName Kubernetes account and '
          'writes its token to $kelolaReaderKubeconfigPath.',
  ].join();

  final confirmed = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => KelolaSheet(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 20, 14, 0),
        child: RiskBand(
          risk: RiskLevel.mutate,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                fileExists
                    ? 'Replace $kelolaSudoersPath?'
                    : 'Write $kelolaSudoersPath?',
                style: KelolaType.display(color: ctx.kc.text, size: 16),
              ),
              const SizedBox(height: 8),
              Text(
                'Mode $kelolaSudoersMode. Includes '
                '${kelolaSudoersGroupsLabel(groups)}.$webLabel$extrasLabel '
                'Kelola will ask for your sudo password once, validate with '
                'visudo, then discard the password. Daily probes stay '
                'passwordless (sudo -n).',
                style: KelolaType.body(color: ctx.kc.muted, size: 13),
              ),
              if (lensServices.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  lensGrantSheetFooter([
                    for (final s in lensServices) ...?previewed[s.id],
                  ]),
                  style: KelolaType.body(color: ctx.kc.dim, size: 12),
                ),
              ],
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(ctx).pop(false),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.of(ctx).pop(true),
                      child: Text(fileExists ? 'Replace' : 'Continue'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
  if (confirmed != true || !context.mounted) {
    return false;
  }

  final password = EphemeralPassword();
  final lifecycle = SudoPasswordLifecycle(password);
  WidgetsBinding.instance.addObserver(lifecycle);
  try {
    final entered = await showPasswordEntrySheet(
      context,
      password: password,
      title: _sudoPasswordTitle,
      body: _sudoPasswordBody,
    );
    if (!entered || !context.mounted) {
      return false;
    }
    final pass = password.read();
    if (pass == null || pass.isEmpty) {
      password.clear();
      return false;
    }

    final groupsLabel = kelolaSudoersGroupsLabel(groups);
    try {
      final installed = await runHostProbe(
        ref: ref,
        context: context,
        host: host,
        facts: resolved,
        probe: SudoersInstallProbe(
          spec: spec,
          groupsLabel: groupsLabel,
          user: login,
          retireUnits: retireUnits,
          journalGroup: journalGroup,
          webUnitGates: webUnitGates,
        ),
        stdinBytes: utf8.encode('$pass\n'),
      );
      await ref
          .read(hostRepositoryProvider)
          .setSudoNeedsPassword(host.id, false);
      final notes = <GrantNote>[
        ...installed.unitRefusals.map(webUnitRefusalCopyParts),
        ...journalGroupNotes(installed.journalGroup, login),
      ];
      if (installed.journalGroup == JournalGroupOutcome.added) {
        await _relearnJournalAccess(ref, host);
      }
      var lensUnconfirmed = false;
      for (final service in lensServices) {
        if (!context.mounted) break;
        final lens = await _installLensRules(
          context: context,
          ref: ref,
          host: host,
          facts: resolved,
          sudo: sudo,
          service: service,
          previewed: previewed[service.id] ?? const [],
          password: password.read,
        );
        notes.addAll(lens.notes);
        if (!lens.confirmed) lensUnconfirmed = true;
      }
      if (k8sReader && context.mounted) {
        notes.addAll(
          await runK8sReaderSetup(
            context: context,
            ref: ref,
            host: host,
            facts: resolved,
            password: password.read,
          ),
        );
      }
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              lensUnconfirmed
                  ? enableLensUnconfirmedSnack
                  : 'sudoers installed · verified',
            ),
          ),
        );
      }
      if (notes.isNotEmpty && context.mounted) {
        // Not awaited: the caller reads again behind it.
        unawaited(
          showModalBottomSheet<void>(
            context: context,
            backgroundColor: Colors.transparent,
            builder: (ctx) => KelolaSheet(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 20, 14, 14),
                child: grantNotesText(
                  ctx,
                  notes: notes,
                  style: KelolaType.body(color: ctx.kc.muted, size: 13),
                ),
              ),
            ),
          ),
        );
      }
      return true;
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e is KelolaException ? e.message : 'sudoers install failed',
            ),
          ),
        );
      }
      return false;
    } finally {
      password.clear();
    }
  } finally {
    WidgetsBinding.instance.removeObserver(lifecycle);
    password.clear();
  }
}

/// The snackbar when the main file went in but a lens rule write failed or
/// gave no answer, so those lines may or may not be on the host.
const enableLensUnconfirmedSnack =
    'sudoers installed · some lens rules not confirmed';

/// The note for [service] when its lens rule write failed or gave no answer.
GrantNote lensUnconfirmedNote(DetectedService service) => (
  lead:
      '${descriptorFor(service.id).label}: could not confirm its lens rules '
      'in ',
  path: kelolaWebSudoersPath,
  tail:
      '. Check Host details → Kelola sudo rules, or run Enable again.',
);

/// The STACK cache for [host]; empty when there is none.
Future<List<DetectedService>> _cachedServices(WidgetRef ref, Host host) async {
  try {
    final store = await ref.read(serviceLensStoreProvider.future);
    return (await store.read(host.id))?.services ?? const [];
  } catch (_) {
    return const [];
  }
}

/// M52c, M53: the host's own services with a lens (never a container) from
/// the STACK cache, plus [current] (the lens that asked), one per id, in
/// [ServiceId] order: nginx, Apache, the databases, PHP-FPM.
List<DetectedService> enableLensServices(
  List<DetectedService> cached,
  DetectedService? current,
) {
  final byId = <ServiceId, DetectedService>{};
  for (final s in [?current, ...cached]) {
    if (!s.inContainer) byId.putIfAbsent(s.id, () => s);
  }
  return [for (final id in ServiceId.values) ?byId[id]];
}

/// `nginx lens`, `nginx and PHP-FPM lenses`, `nginx, MariaDB and PHP-FPM
/// lenses`.
String enableLensLabel(List<DetectedService> services) {
  final names = [for (final s in services) descriptorFor(s.id).label];
  if (names.isEmpty) return '';
  final list = names.length == 1
      ? names.single
      : '${names.sublist(0, names.length - 1).join(', ')} and ${names.last}';
  return '$list ${names.length == 1 ? 'lens' : 'lenses'}';
}

/// M53 Decision 2: on sudo-rs or an unknown sudo the preview offers no
/// database line and says this instead.
const enableDbClassicOnlyCopy =
    'Database rules need classic sudo; use the setup SQL in the lens.';

/// [service]'s lens read grant: the web lens's, PHP-FPM's, or a database's
/// (classic [sudo] only). [webLens] / [fpmLens] add the lines a read names
/// (certificates, logs and the tools that read them).
WebSudoersGrant? _lensGrant({
  required Host host,
  required DetectedService service,
  required HostFacts facts,
  required SudoFlavor sudo,
  WebLens? webLens,
  PhpFpmLens? fpmLens,
}) {
  return switch (descriptorFor(service.id).family) {
    ServiceFamily.web => webReadGrantFor(
      host: host,
      service: service,
      facts: facts,
      lens: webLens,
    ),
    ServiceFamily.database => dbReadGrant(
      host: host,
      service: service,
      facts: facts,
      flavor: sudo,
    ),
    _ when service.id == ServiceId.phpFpm => phpFpmReadGrant(
      host: host,
      service: service,
      facts: facts,
      lens: fpmLens,
    ),
    _ => null,
  };
}

/// M52d: the login joined systemd-journal, which only a new login sees.
/// Drops the pooled exec connections and reads the facts again, so the
/// journal screens learn plain access instead of a stale sudo or denied.
Future<void> _relearnJournalAccess(WidgetRef ref, Host host) async {
  try {
    final pool = ref.read(sessionPoolProvider);
    await pool.dropExecClients(host.id);
    final facts = await pool.execute(host, const HostFactsProbe());
    await ref.read(hostRepositoryProvider).saveFacts(host.id, facts);
  } catch (_) {
    // The next facts read learns it instead.
  }
}

/// M52d: what the result says about [login]'s systemd-journal membership,
/// when it did not simply work.
List<GrantNote> journalGroupNotes(JournalGroupOutcome outcome, String login) {
  return switch (outcome) {
    JournalGroupOutcome.failed => [
      (
        lead: 'Logs: could not add $login to $kelolaJournalGroup. Run ',
        path: 'usermod -aG $kelolaJournalGroup $login',
        tail: ' on the host.',
      ),
    ],
    JournalGroupOutcome.noGroup => [
      (
        lead: 'Logs: this host has no ',
        path: kelolaJournalGroup,
        tail: ' group, so journal reads still need your own sudo.',
      ),
    ],
    _ => const [],
  };
}

/// M52c: installs [service]'s lens read lines in [kelolaWebSudoersPath] with
/// the password the user already gave, through the same `WebSudoersGrant`
/// and host-side checks as the old per-lens grant. Certificate and log
/// paths come from the config dump (web) or the lens read (PHP-FPM's log
/// and `tail`), which may need the first lines, so the lens is read again
/// once and a second round adds what it found. A database line needs no
/// read: one round. Only [previewed] lines and lines the user adds in
/// [confirmExtraWebLensLines] are written. [password] is read before each
/// write; null (cleared) stops. Returns what the host left out, and
/// `confirmed: false` when a write failed or gave no answer (with a
/// [lensUnconfirmedNote]); a failure here never undoes the main file.
Future<({List<GrantNote> notes, bool confirmed})> _installLensRules({
  required BuildContext context,
  required WidgetRef ref,
  required Host host,
  required HostFacts facts,
  required SudoFlavor sudo,
  required DetectedService service,
  required List<String> previewed,
  required String? Function() password,
}) async {
  final notes = <GrantNote>[];
  final family = descriptorFor(service.id).family;
  final reads = family == ServiceFamily.web || service.id == ServiceId.phpFpm;

  /// The grant after a fresh lens read, and whether that read succeeded.
  Future<({WebSudoersGrant? grant, bool read})> readGrant() async {
    if (!reads) {
      return (
        grant: _lensGrant(host: host, service: service, facts: facts, sudo: sudo),
        read: true,
      );
    }
    WebLens? webLens;
    PhpFpmLens? fpmLens;
    try {
      if (family == ServiceFamily.web) {
        webLens = await runHostProbe(
          ref: ref,
          context: context,
          host: host,
          facts: facts,
          probe: WebLensProbe(
            id: service.id,
            binaries: service.binaries,
            unit: service.unit,
          ),
        );
      } else {
        fpmLens = await runHostProbe(
          ref: ref,
          context: context,
          host: host,
          facts: facts,
          probe: PhpFpmLensProbe(service: service, allowSudo: false),
        );
      }
    } catch (_) {
      // The first round still writes the previewed lines.
    }
    return (
      grant: _lensGrant(
        host: host,
        service: service,
        facts: facts,
        sudo: sudo,
        webLens: webLens,
        fpmLens: fpmLens,
      ),
      read: webLens != null || fpmLens != null,
    );
  }

  var confirmed = true;
  final approved = <String>{...previewed};
  final declined = <String>{};
  final installed = <String>{};
  for (var round = 0; round < 2 && context.mounted; round++) {
    final (:grant, :read) = await readGrant();
    if (!context.mounted) break;
    final full = grant;
    if (full == null) break;
    final extra = [
      for (final l in full.lines)
        if (!approved.contains(l) && !declined.contains(l)) l,
    ];
    if (extra.isNotEmpty) {
      final ok = await confirmExtraWebLensLines(
        context: context,
        service: service,
        lines: extra,
      );
      if (!context.mounted) break;
      (ok ? approved : declined).addAll(extra);
    }
    final written = full.onlyLines(approved);
    if (written == null || written.lines.every(installed.contains)) break;
    final pass = password();
    if (pass == null || pass.isEmpty) break;
    try {
      final r = await runHostProbe(
        ref: ref,
        context: context,
        host: host,
        facts: facts,
        probe: WebSudoersGrantProbe(written),
        stdinBytes: utf8.encode('$pass\n'),
      );
      notes
        ..clear()
        ..addAll(webGrantNotes(config: r.config, skipped: r.skipped));
    } on WebGrantRefusedException catch (e) {
      notes
        ..clear()
        ..addAll(webGrantNotes(config: e.config, skipped: e.skipped));
    } on WebGrantUntrustedException catch (e) {
      // The host answered: an untrusted binary, nothing installed.
      notes
        ..clear()
        ..add((lead: e.message, path: '', tail: ''));
      break;
    } on KelolaException catch (e) {
      // e.g. a lost connection or a timeout: the host's answer is unknown,
      // so the lines are not claimed.
      notes
        ..clear()
        ..add((lead: e.message, path: '', tail: ''))
        ..add(lensUnconfirmedNote(service));
      confirmed = false;
      break;
    } catch (_) {
      notes.add(lensUnconfirmedNote(service));
      confirmed = false;
      break;
    }
    installed.addAll(written.lines);
    // A full lens read already named the certificates and logs.
    if (read) break;
  }
  return (notes: notes, confirmed: confirmed);
}

/// Title of the sheet that shows lens lines found after the preview.
/// PHP-FPM only ever adds its error log.
String webExtraLinesTitle(DetectedService service) =>
    service.id == ServiceId.phpFpm
    ? 'Add ${descriptorFor(service.id).label} log lines?'
    : 'Add ${descriptorFor(service.id).label} certificate and log lines?';

/// Body of that sheet.
const webExtraLinesBody =
    'The server config names these files. Each line lets this login read '
    'that file as root without a password. Kelola writes them only if you '
    'add them here; skipped lines are not written.';

/// Shows [lines] (exact, mono) for [kelolaWebSudoersPath], found after the
/// preview, and returns true only when the user taps Add lines. Uses the
/// password already given; never asks again.
Future<bool> confirmExtraWebLensLines({
  required BuildContext context,
  required DetectedService service,
  required List<String> lines,
}) async {
  final ok = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    isDismissible: false,
    enableDrag: false,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      final c = ctx.kc;
      return KelolaSheet(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 20, 14, 0),
          child: RiskBand(
            risk: RiskLevel.mutate,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  webExtraLinesTitle(service),
                  style: KelolaType.display(color: c.text, size: 16),
                ),
                const SizedBox(height: 8),
                Text(
                  webExtraLinesBody,
                  style: KelolaType.body(color: c.muted, size: 13),
                ),
                const SizedBox(height: 12),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 260),
                  child: SingleChildScrollView(
                    child: SelectableText(
                      '$kelolaWebSudoersPath\n${lines.join('\n')}',
                      style: KelolaType.mono(color: c.text, size: 11),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(ctx).pop(false),
                        child: const Text('Skip'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        onPressed: () => Navigator.of(ctx).pop(true),
                        child: const Text('Add lines'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
  return ok == true;
}

/// M52c: the one-tap preview cannot list certificate and log lines yet.
const webOneTapCertsLaterNote =
    'Certificate and log lines for each lens are shown for one more tap once '
    'the config can be read, and pass the same checks. Lines already in '
    '$kelolaWebSudoersPath are kept; remove stale ones in '
    '$kelolaSudoRulesPlace.';

/// The grant sheet's trade-off line for the lens [lines] about to be
/// written: who they run as (root; PostgreSQL's line as postgres), and the
/// config test's host-side check only when a config-test line (`-t`, `-T`,
/// `-S`, `-M`) is among them. [webGrantSheetFooter] for the web lenses.
String lensGrantSheetFooter(List<String> lines) {
  final pg = lines.any((l) => l.contains(' ALL=(postgres) '));
  final root = lines.any((l) => l.contains(' ALL=(root) '));
  final runs = pg && !root
      ? 'as postgres'
      : pg
      ? 'as root (the PostgreSQL line as postgres)'
      : 'as root';
  final configTest = lines.any(
    (l) =>
        l.contains(' ALL=(root) ') &&
        const [' -t', ' -T', ' -S', ' -M'].any(l.endsWith),
  );
  return 'These rules let this login run the listed commands $runs.'
      '${configTest ? ' $_configTestFooter' : ''}';
}

const _configTestFooter =
    'The config test loads modules named in the server config, so Kelola '
    'adds it only when that config and its module directories are '
    'root-owned and not writable by others.';

/// The web grant sheet's trade-off line (fix 1: enforced on the host).
const webGrantSheetFooter =
    'These rules let this login run the listed commands as root. The config '
    'test loads modules named in the server config, so Kelola adds it only '
    'when that config and its module directories are root-owned and not '
    'writable by others.';

/// One line of grant result copy: [lead], a host path, [tail].
typedef GrantNote = ({String lead, String path, String tail});

/// The "not granted" lines for a web grant result, config test first.
List<GrantNote> webGrantNotes({
  WebGrantConfigRefusal? config,
  List<String> skipped = const [],
}) => [
  if (config != null) webGrantConfigCopyParts(config),
  ...skipped.map(webGrantSkippedCopyParts),
];

/// [notes] as one text, each on its own line after [head] (if any), with
/// every host path in mono. [style] is the human copy's style.
Text grantNotesText(
  BuildContext context, {
  String? head,
  required List<GrantNote> notes,
  required TextStyle style,
}) {
  final mono = KelolaType.mono(
    color: style.color ?? context.kc.text,
    size: style.fontSize ?? 13,
  );
  final spans = <InlineSpan>[];
  for (final n in notes) {
    if (spans.isNotEmpty || head != null) spans.add(const TextSpan(text: '\n'));
    spans
      ..add(TextSpan(text: n.lead))
      ..add(TextSpan(text: n.path, style: mono))
      ..add(TextSpan(text: n.tail));
  }
  return Text.rich(TextSpan(text: head, style: style, children: spans));
}

/// Clears [EphemeralPassword] when the app leaves the foreground.
class SudoPasswordLifecycle with WidgetsBindingObserver {
  SudoPasswordLifecycle(this._password);

  final EphemeralPassword _password;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached ||
        state == AppLifecycleState.hidden) {
      _password.clear();
    }
  }
}

class _EnableSudoPreviewSheet extends StatelessWidget {
  const _EnableSudoPreviewSheet({
    required this.user,
    required this.facts,
    required this.groups,
    required this.sudo,
    required this.fileExists,
    this.units = const [],
    this.retireUnits = false,
    this.journalGroup = false,
    this.webLines = const [],
    this.dbClassicOnly = false,
    this.k8sFlavor = KubectlFlavor.none,
  });

  /// M53: a database lens is on the host, but its line needs classic sudo.
  final bool dbClassicOnly;

  /// M52e: the host's Kubernetes CLI; `k3s` and `kubectl` get the reader.
  final KubectlFlavor k8sFlavor;

  /// M52c: the first exact lens lines for [kelolaWebSudoersPath]; certificate
  /// and log lines follow once the config can be read.
  final List<String> webLines;

  final String user;
  final HostFacts facts;
  final Set<KelolaSudoersGroup> groups;
  final SudoFlavor sudo;
  final bool fileExists;

  /// Services that get exact lifecycle lines (every sudo tier).
  final List<String> units;

  /// M52d: lines already in [kelolaUnitSudoersPath] move into this file.
  final bool retireUnits;

  /// M52d: [user] joins [kelolaJournalGroup] for journal reads.
  final bool journalGroup;

  @override
  Widget build(BuildContext context) {
    final c = context.kc;
    final spec = buildKelolaSudoersSpec(
      user: user,
      facts: facts,
      groups: groups,
      sudo: sudo,
      units: units,
    );
    final tierNote = kelolaSudoersTierNote(sudo);
    final k8sNote = k8sReaderPreviewNote(k8sFlavor);
    final k8sReader = kelolaReaderSupported(k8sFlavor);
    return KelolaSheet(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 18, 14, 0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Enable Kelola sudo',
              style: KelolaType.display(color: c.text, size: 16),
            ),
            const SizedBox(height: 6),
            Text(
              'Writes $kelolaSudoersPath (mode $kelolaSudoersMode) for '
              '${kelolaSudoersGroupsLabel(groups)}. '
              '${fileExists ? 'File already exists and will be replaced if you continue. ' : ''}'
              'Optional — Kelola stays useful with zero sudo.',
              style: KelolaType.body(color: c.muted, size: 13),
            ),
            if (tierNote != null) ...[
              const SizedBox(height: 8),
              Text(tierNote, style: KelolaType.body(color: c.muted, size: 13)),
            ],
            if (k8sNote != null) ...[
              const SizedBox(height: 8),
              Text(k8sNote, style: KelolaType.body(color: c.muted, size: 13)),
            ],
            if (groups.contains(KelolaSudoersGroup.services)) ...[
              const SizedBox(height: 8),
              Text(
                '$kelolaServicesFoundNote $kelolaServicesConfigAsRootNote',
                style: KelolaType.body(color: c.muted, size: 13),
              ),
            ],
            const SizedBox(height: 12),
            Container(
              constraints: const BoxConstraints(maxHeight: 220),
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
              decoration: BoxDecoration(
                color: c.surface2,
                border: Border.all(color: c.line),
                borderRadius: BorderRadius.circular(KelolaRadii.sm),
              ),
              child: SingleChildScrollView(
                child: SelectableText(
                  [
                    spec.content.trimRight(),
                    if (retireUnits)
                      '# + this login\'s service lines from '
                          '$kelolaUnitSudoersPath, if it exists; it is '
                          'removed once nothing else is in it',
                    if (journalGroup) ...[
                      '',
                      '# logs: no sudo rule, group membership',
                      'usermod -aG $kelolaJournalGroup $user',
                    ],
                    if (webLines.isNotEmpty) ...[
                      '',
                      '# path: $kelolaWebSudoersPath  mode: 0440',
                      ...webLines,
                    ],
                    if (k8sReader) ...['', ...k8sReaderPreviewLines()],
                  ].join('\n'),
                  style: KelolaType.mono(color: c.text, size: 11),
                ),
              ),
            ),
            if (webLines.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                webOneTapCertsLaterNote,
                style: KelolaType.body(color: c.muted, size: 12),
              ),
            ],
            if (dbClassicOnly) ...[
              const SizedBox(height: 8),
              Text(
                enableDbClassicOnlyCopy,
                style: KelolaType.body(color: c.muted, size: 12),
              ),
            ],
            const SizedBox(height: 14),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Review and apply'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Opens the same full-set enable flow from a sudo hint (Packages / Firewall / host).
Future<void> openEnableKelolaSudoFromHint({
  required BuildContext context,
  required WidgetRef ref,
  required Host host,
  HostFacts? facts,
  SudoHintKind? kind,
}) {
  // [kind] is kept for call-site compatibility; apply is always the full set.
  return runEnableKelolaSudoFlow(
    context: context,
    ref: ref,
    host: host,
    facts: facts,
  ).then((_) {});
}
