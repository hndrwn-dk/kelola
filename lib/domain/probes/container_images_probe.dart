import 'package:kelola/domain/containers/container_engine.dart';
import 'package:kelola/domain/containers/container_images.dart';
import 'package:kelola/domain/containers/container_images_parser.dart';
import 'package:kelola/domain/exceptions.dart';
import 'package:kelola/domain/facts/host_facts.dart';
import 'package:kelola/domain/probes/probe.dart';
import 'package:kelola/domain/risk/risk_level.dart';
import 'package:kelola/domain/sudo_hint.dart';
import 'package:kelola/domain/units/shell_quote.dart';

class ContainerImagesProbe extends Probe<ContainerImageInventory> {
  const ContainerImagesProbe({this.engine = 'docker'});

  final String engine;

  @override
  String get auditTitle => 'Listed container images';

  @override
  String command(HostFacts facts) {
    if (engine == 'podman') {
      return containerEngineScript(
        engine: engine,
        body: '''
echo "---IMAGES---"
run images --format json
''',
      );
    }
    // `-v` lists each image, so the untagged ones prune deletes can be told
    // apart. The plain table's RECLAIMABLE also counts tagged images.
    return containerEngineScript(
      engine: engine,
      body: r'''
echo "---IMAGES---"
run images --format '{{json .}}'
echo "---DF---"
run system df -v --format '{{json .Images}}'
''',
    );
  }

  @override
  ContainerImageInventory parse(String stdout, String stderr, int exitCode) {
    if (looksLikeSudoPasswordPrompt(stderr) ||
        looksLikeSudoPasswordPrompt(stdout)) {
      throw SudoRequiredException(
        SudoHintContext(
          kind: SudoHintKind.containerRead,
          binary: engine == 'podman' ? '/usr/bin/podman' : '/usr/bin/docker',
          verb: 'images',
        ),
      );
    }
    final inventory =
        const ContainerImagesParser().parse(stdout, engine: engine);
    final error = stderr.trim();
    if (exitCode != 0 && inventory.images.isEmpty && error.isNotEmpty) {
      // Both reads fail the same way when the daemon is down: say it once.
      throw KelolaException(error.split('\n').toSet().join('\n'));
    }
    return inventory;
  }

  @override
  bool get needsSudo => false;

  @override
  RiskLevel get risk => RiskLevel.read;

  @override
  Duration get timeout => const Duration(seconds: 25);
}
