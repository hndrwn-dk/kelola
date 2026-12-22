import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kelola/data/handoff/incoming_handoff_file.dart';
import 'package:kelola/design/kelola_theme.dart';
import 'package:kelola/domain/deep_link.dart';
import 'package:kelola/presentation/kelola_link_open.dart';
import 'package:kelola/presentation/app_lock_gate.dart';
import 'package:kelola/presentation/handoff/handoff_import_screen.dart';
import 'package:kelola/presentation/handoff/key_activity_screen.dart';
import 'package:kelola/presentation/handoff/new_phone_qr_screen.dart';
import 'package:kelola/presentation/handoff/old_phone_scan_screen.dart';
import 'package:kelola/presentation/handoff_routes.dart';
import 'package:kelola/presentation/screens/boot_gate.dart';
import 'package:kelola/presentation/theme/kelola_theme.dart' as legacy;
import 'package:kelola/providers.dart';

final kelolaNavigatorKey = GlobalKey<NavigatorState>();

class KelolaApp extends StatefulWidget {
  const KelolaApp({super.key, this.home});

  final Widget? home;

  @override
  State<KelolaApp> createState() => _KelolaAppState();
}

class _KelolaAppState extends State<KelolaApp> {
  static const _links = MethodChannel('com.tursinalabs.kelola/links');

  /// M60.2: a `.kelola` file shared to or opened with Kelola (Android).
  final _incoming = IncomingHandoffFileChannel();

  /// Design-system theme, plus the pre-retrofit [legacy.KelolaColors]
  /// extension so unmigrated screens keep resolving colors until Phase 3.
  ThemeData _theme() {
    return buildKelolaDarkTheme().copyWith(
      extensions: const [
        KelolaColors.dark,
        legacy.KelolaColors.dark,
      ],
    );
  }

  @override
  void initState() {
    super.initState();
    _links.setMethodCallHandler((call) async {
      if (call.method == 'opened' && call.arguments is String) {
        await _openLink(call.arguments as String);
      }
    });
    if (defaultTargetPlatform == TargetPlatform.android) {
      // After the first frame, so the navigator exists for a launch file.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          unawaited(_incoming.start(_openIncomingFile));
        }
      });
    }
  }

  @override
  void dispose() {
    _links.setMethodCallHandler(null);
    _incoming.stop();
    super.dispose();
  }

  /// Opens the import screen with the bytes in memory. Never imports: the
  /// user compares the file code first. Behind the app lock the screen
  /// stays hidden until unlock (the navigator is offstage while locked).
  void _openIncomingFile(IncomingHandoffFile file) {
    final nav = kelolaNavigatorKey.currentState;
    if (nav == null || !nav.mounted) {
      file.wipe();
      return;
    }
    unawaited(nav.push(HandoffImportScreen.route(file)));
  }

  Future<void> _openLink(String raw) async {
    final context = kelolaNavigatorKey.currentContext;
    if (context != null) {
      final scope = AppLockScope.maybeOf(context);
      if (scope != null && scope.locked) {
        scope.enqueueLink(raw);
        return;
      }
    }
    await _openUnlockedLink(raw);
  }

  Future<void> _openUnlockedLink(String raw) async {
    final nav = kelolaNavigatorKey.currentState;
    final context = kelolaNavigatorKey.currentContext;
    if (nav == null || context == null || !context.mounted) {
      return;
    }
    final repo = ProviderScope.containerOf(context).read(hostRepositoryProvider);
    final dash = await dashboardForLink(repo, parseKelolaLink(raw));
    if (dash == null || !nav.mounted) {
      return;
    }
    nav.push(
      MaterialPageRoute<void>(
        builder: (_) => dash,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = _theme();
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarContrastEnforced: false,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: MaterialApp(
        navigatorKey: kelolaNavigatorKey,
        title: 'Kelola',
        debugShowCheckedModeBanner: false,
        theme: theme,
        darkTheme: theme,
        themeMode: ThemeMode.dark,
        home: widget.home ?? const BootGate(),
        routes: {
          newPhoneHandoffRoute: (_) => const NewPhoneQrScreen(),
          oldPhoneHandoffRoute: (_) => const OldPhoneScanScreen(),
          keyActivityRoute: (_) => const KeyActivityScreen(),
        },
        builder: (context, child) {
          return AppLockGate(
            onUnlockedLink: _openUnlockedLink,
            child: child ?? const SizedBox.shrink(),
          );
        },
      ),
    );
  }
}
