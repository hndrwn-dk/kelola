import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kelola/data/services/service_lens_store.dart';
import 'package:kelola/domain/services/lens_memo.dart';
import 'package:kelola/domain/services/service_catalog.dart';
import 'package:kelola/domain/services/service_detection.dart';
import 'package:kelola/providers.dart';

ServiceDetection _det({String version = '1.24.0', DateTime? at}) =>
    ServiceDetection(
      services: [
        DetectedService(
          id: ServiceId.nginx,
          state: ServiceState.running,
          unit: 'nginx.service',
          version: version,
          binaries: const {'nginx': '/usr/sbin/nginx'},
        ),
      ],
      listeningPorts: const [80, 443],
      readAt: at ?? DateTime.utc(2026, 11, 4, 10),
    );

void main() {
  late Directory dir;
  late File file;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('kelola_lens');
    file = File('${dir.path}/service_lens.json');
  });

  tearDown(() => dir.delete(recursive: true));

  test('write then read', () async {
    await ServiceLensStore(file).write('h1', _det());
    final back = await ServiceLensStore(file).read('h1');
    expect(back, isNotNull);
    expect(back!.readAt, DateTime.utc(2026, 11, 4, 10));
    expect(back.listeningPorts, [80, 443]);
    expect(back.services.single.id, ServiceId.nginx);
    expect(back.services.single.version, '1.24.0');
    expect(back.services.single.binaries['nginx'], '/usr/sbin/nginx');
    expect(await ServiceLensStore(file).read('other'), isNull);
  });

  test('readAll returns all hosts', () async {
    final store = ServiceLensStore(file);
    await store.write('h1', _det());
    await store.write('h2', _det(version: '1.26.0'));
    final all = await ServiceLensStore(file).readAll();
    expect(all.keys.toSet(), {'h1', 'h2'});
    expect(all['h2']!.services.single.version, '1.26.0');
  });

  test('remove forgets host', () async {
    final store = ServiceLensStore(file);
    await store.write('h1', _det());
    await store.write('h2', _det());
    await store.remove('h1');
    expect(await store.read('h1'), isNull);
    expect(await ServiceLensStore(file).read('h2'), isNotNull);
    await store.remove('never-there');
  });

  test('corrupt file reads as empty and next write succeeds', () async {
    file.writeAsStringSync('{not json');
    final store = ServiceLensStore(file);
    expect(await store.readAll(), isEmpty);
    expect(await store.read('h1'), isNull);
    await store.write('h1', _det());
    expect(await ServiceLensStore(file).read('h1'), isNotNull);
    expect(jsonDecode(file.readAsStringSync()), isA<Map>());
  });

  test('junk entries are skipped, good ones kept', () async {
    file.writeAsStringSync(
      jsonEncode({
        'bad': 'x',
        'worse': {'at': 'nope'},
        'good': _det().toJson(),
      }),
    );
    final all = await ServiceLensStore(file).readAll();
    expect(all.keys, ['good']);
  });

  test('concurrent writes are all kept', () async {
    final store = ServiceLensStore(file);
    await Future.wait([
      for (var i = 0; i < 10; i++) store.write('h$i', _det()),
    ]);
    expect((await ServiceLensStore(file).readAll()).length, 10);
  });

  test('memory store round-trips', () async {
    final store = ServiceLensStore.memory();
    await store.write('h1', _det());
    expect((await store.read('h1'))!.listeningPorts, [80, 443]);
    await store.remove('h1');
    expect(await store.readAll(), isEmpty);
  });

  test(
    'forgetServiceLens removes the entry and swallows a failing store',
    () async {
      final store = ServiceLensStore.memory();
      await store.write('h1', _det());
      await forgetServiceLens(Future.value(store), 'h1');
      expect(await store.read('h1'), isNull);
      await forgetServiceLens(Future.error(StateError('no dir')), 'h1');
    },
  );

  group('lens memo', () {
    late File memoFile;
    setUp(() => memoFile = File('${dir.path}/service_lens_memo.json'));

    LensMemo sample() => LensMemo(
      dbAccess: const {
        ServiceId.mariadb: DbAccess.denied,
        ServiceId.postgres: DbAccess.plain,
      },
      apacheModPhp: true,
      modPhpReadAt: DateTime.utc(2026, 11, 5, 8),
    );

    test('the memo is written whole through a temp file, then renamed '
        'over the old one', () async {
      // A temp file left by an interrupted write is replaced, never read.
      final tmp = File('${memoFile.path}.tmp')..writeAsStringSync('{"h1":');
      memoFile.writeAsStringSync('{}');
      await ServiceLensStore(
        file,
        memoFile: memoFile,
      ).updateMemo('h1', (_) => sample());
      expect(tmp.existsSync(), isFalse);
      final back = await ServiceLensStore(
        file,
        memoFile: memoFile,
      ).readMemo('h1');
      expect(back?.apacheModPhp, isTrue);
    });

    test('round-trips through the file', () async {
      await ServiceLensStore(
        file,
        memoFile: memoFile,
      ).updateMemo('h1', (_) => sample());
      final back = await ServiceLensStore(
        file,
        memoFile: memoFile,
      ).readMemo('h1');
      expect(back!.dbAccess, {
        ServiceId.mariadb: DbAccess.denied,
        ServiceId.postgres: DbAccess.plain,
      });
      expect(back.apacheModPhp, isTrue);
      expect(back.modPhpReadAt, DateTime.utc(2026, 11, 5, 8));
      expect(await ServiceLensStore(file, memoFile: memoFile).readMemo('x'),
          isNull);
      final all = await ServiceLensStore(
        file,
        memoFile: memoFile,
      ).readAllMemos();
      expect(all.keys, ['h1']);
    });

    test('fromJson skips unknown ids and legs', () {
      final m = LensMemo.fromJson({
        'dbAccess': {
          'mariadb': 'sudo',
          'oracle': 'plain',
          'postgres': 'telepathy',
        },
      });
      expect(m!.dbAccess, {ServiceId.mariadb: DbAccess.sudo});
      expect(LensMemo.fromJson('junk'), isNull);
    });

    test('corrupt memo reads as empty and detection is still read', () async {
      final store = ServiceLensStore(file, memoFile: memoFile);
      await store.write('h1', _det());
      memoFile.writeAsStringSync('{not json');
      expect(await store.readAllMemos(), isEmpty);
      expect(await store.readMemo('h1'), isNull);
      expect(await store.read('h1'), isNotNull);
      await store.updateMemo('h1', (_) => sample());
      expect((await store.readMemo('h1'))!.apacheModPhp, isTrue);
    });

    test('write(detection) does not touch the memo', () async {
      final store = ServiceLensStore(file, memoFile: memoFile);
      await store.updateMemo('h1', (_) => sample());
      final before = memoFile.readAsStringSync();
      await store.write('h1', _det());
      expect(memoFile.readAsStringSync(), before);
      expect((await store.readMemo('h1'))!.apacheModPhp, isTrue);
    });

    test('remove clears detection and memo', () async {
      final store = ServiceLensStore(file, memoFile: memoFile);
      await store.updateMemo('h1', (_) => sample());
      await store.updateMemo('h2', (_) => sample());
      await store.remove('h1');
      expect(await store.readMemo('h1'), isNull);
      expect(await store.readMemo('h2'), isNotNull);
      // Memo-only host (no detection) is still cleared.
      expect(await store.read('h1'), isNull);
    });

    test('concurrent updateMemo and write lose nothing', () async {
      final store = ServiceLensStore(file, memoFile: memoFile);
      await Future.wait([
        for (var i = 0; i < 10; i++) ...[
          store.write('h$i', _det()),
          store.updateMemo(
            'h$i',
            (c) => c.copyWith(apacheModPhp: i.isEven),
          ),
          store.updateMemo(
            'h$i',
            (c) => c.copyWith(
              dbAccess: {...c.dbAccess, ServiceId.mysql: DbAccess.sudo},
            ),
          ),
        ],
      ]);
      final fresh = ServiceLensStore(file, memoFile: memoFile);
      expect((await fresh.readAll()).length, 10);
      final memos = await fresh.readAllMemos();
      expect(memos.length, 10);
      expect(memos['h2']!.apacheModPhp, isTrue);
      expect(memos['h3']!.apacheModPhp, isFalse);
      expect(memos['h3']!.dbAccess[ServiceId.mysql], DbAccess.sudo);
    });

    test('memory store keeps memos and remove clears them', () async {
      final store = ServiceLensStore.memory();
      await store.updateMemo('h1', (_) => sample());
      expect((await store.readMemo('h1'))!.apacheModPhp, isTrue);
      await forgetServiceLens(Future.value(store), 'h1');
      expect(await store.readAllMemos(), isEmpty);
    });
  });
}
