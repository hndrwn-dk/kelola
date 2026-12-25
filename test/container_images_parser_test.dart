import 'package:flutter_test/flutter_test.dart';
import 'package:kelola/domain/containers/container_images_parser.dart';
import 'package:kelola/domain/probes/container_images_probe.dart';
import 'package:kelola/domain/probes/container_prune_probe.dart';
import 'package:kelola/domain/exceptions.dart';
import 'package:kelola/domain/facts/host_facts.dart';

void main() {
  test('docker images are sorted by size descending', () {
    const raw = '''
---IMAGES---
{"ID":"ccc","Repository":"busybox","Tag":"latest","Size":"4.5MB"}
{"ID":"aaa","Repository":"linuxserver/plex","Tag":"latest","Size":"1.2GB"}
{"ID":"bbb","Repository":"nginx","Tag":"latest","Size":"187MB"}
''';
    final inv = const ContainerImagesParser().parse(raw, engine: 'docker');
    expect(inv.images.map((i) => i.repository),
        ['linuxserver/plex', 'nginx', 'busybox']);
  });

  test('docker prune size counts only untagged images no container uses', () {
    // `image prune -f` keeps tagged images, used or not.
    const raw = r'''
---IMAGES---
{"ID":"aaa","Repository":"nginx","Tag":"latest","Size":"187MB"}
---DF---
[{"Containers":"0","ID":"sha256:1","Repository":"\u003cnone\u003e","SharedSize":"2B","Size":"6.01MB","Tag":"\u003cnone\u003e","UniqueSize":"6.01MB"},{"Containers":"0","ID":"sha256:2","Repository":"\u003cnone\u003e","SharedSize":"50MB","Size":"50.5MB","Tag":"\u003cnone\u003e","UniqueSize":"500kB"},{"Containers":"1","ID":"sha256:3","Repository":"\u003cnone\u003e","SharedSize":"0B","Size":"80MB","Tag":"\u003cnone\u003e","UniqueSize":"80MB"},{"Containers":"0","ID":"sha256:4","Repository":"nginx","SharedSize":"0B","Size":"187MB","Tag":"\u003cnone\u003e","UniqueSize":"187MB"},{"Containers":"0","ID":"sha256:5","Repository":"busybox","SharedSize":"0B","Size":"19.79MB","Tag":"latest","UniqueSize":"19.79MB"}]
''';
    final inv = const ContainerImagesParser().parse(raw, engine: 'docker');
    expect(inv.prunableCount, 2);
    expect(inv.reclaimableBytes, 6510000);
    expect(inv.reclaimableLabel, '6.5MB');
  });

  test('docker with only tagged images has nothing to prune', () {
    const raw = '''
---IMAGES---
---DF---
[{"Containers":"0","ID":"sha256:5","Repository":"busybox","SharedSize":"0B","Size":"19.79MB","Tag":"latest","UniqueSize":"19.79MB"}]
''';
    final inv = const ContainerImagesParser().parse(raw, engine: 'docker');
    expect(inv.prunableCount, 0);
  });

  test('an unreadable size is unknown, never a guess', () {
    for (final df in [
      '',
      'junk',
      '[{"Containers":"0","Repository":"<none>","Tag":"<none>","UniqueSize":"N/A"}]',
    ]) {
      final inv = const ContainerImagesParser()
          .parse('---IMAGES---\n---DF---\n$df\n', engine: 'docker');
      expect(inv.reclaimableLabel, '', reason: df);
      expect(inv.prunableCount, isNot(0), reason: df);
    }
  });

  test('podman images sort by size and count untagged ones for prune', () {
    const raw = '''
---IMAGES---
[{"Id":"b","Names":["alpine:latest"],"Size":8000000,"Containers":0},{"Id":"a","Names":["postgres:16"],"Size":800000000,"Containers":1},{"Id":"c","Names":null,"Dangling":true,"Size":12000000,"SharedSize":2000000,"Containers":0},{"Id":"d","Dangling":true,"Size":70000000,"Containers":2}]
''';
    final inv = const ContainerImagesParser().parse(raw, engine: 'podman');
    expect(inv.images.first.repository, contains('postgres'));
    expect(inv.prunableCount, 1);
    expect(inv.reclaimableLabel, '10.0MB');
  });

  test('a failed read reports the engine error instead of an empty list', () {
    const down = 'Cannot connect to the Docker daemon at unix:///var/run/docker.sock. Is the docker daemon running?';
    expect(
      () => const ContainerImagesProbe()
          .parse('---IMAGES---\n---DF---\n', '$down\n$down\n', 1),
      throwsA(isA<KelolaException>().having(
          (e) => e.message, 'message', down)),
    );
  });

  test('images probe is read; prune probe is destructive and never auto-runs', () {
    const list = ContainerImagesProbe(engine: 'docker');
    const prune = ContainerPruneProbe(engine: 'docker');
    expect(list.risk.name, 'read');
    expect(list.command(HostFacts.undiscovered), contains('run images'));
    expect(list.command(HostFacts.undiscovered), contains('system df'));
    expect(prune.risk.name, 'destructive');
    expect(prune.command(HostFacts.undiscovered), contains('image prune'));
    expect(prune.command(HostFacts.undiscovered), isNot(contains('prune -af')));
  });
}
