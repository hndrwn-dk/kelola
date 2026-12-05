import 'package:flutter_test/flutter_test.dart';
import 'package:kelola/domain/services/service_catalog.dart';
import 'package:kelola/domain/services/service_detection.dart';
import 'package:kelola/domain/services/stack_label.dart';

DetectedService _s(
  ServiceId id, {
  ServiceState state = ServiceState.running,
  String? container,
}) => DetectedService(id: id, state: state, container: container);

ServiceDetection _d(List<DetectedService> services) => ServiceDetection(
  services: services,
  listeningPorts: const [],
  readAt: DateTime.utc(2026, 11, 10, 12),
);

void main() {
  group('StackLabel', () {
    test('text', () {
      expect(StackLabel.lamp.text, 'LAMP');
      expect(StackLabel.lemp.text, 'LEMP');
      expect(StackLabel.lepp.text, 'LEPP');
      expect(StackLabel.lapp.text, 'LAPP');
    });
  });

  group('stackLabelFor', () {
    final cases =
        <
          ({
            String name,
            List<DetectedService> services,
            bool? modPhp,
            StackLabel? want,
          })
        >[
          (
            name: 'nginx + mariadb + php-fpm',
            services: [
              _s(ServiceId.nginx),
              _s(ServiceId.mariadb),
              _s(ServiceId.phpFpm),
            ],
            modPhp: null,
            want: StackLabel.lemp,
          ),
          (
            name: 'nginx + mysql + php-fpm',
            services: [
              _s(ServiceId.nginx),
              _s(ServiceId.mysql),
              _s(ServiceId.phpFpm),
            ],
            modPhp: null,
            want: StackLabel.lemp,
          ),
          (
            name: 'apache + mysql + php-fpm',
            services: [
              _s(ServiceId.apache),
              _s(ServiceId.mysql),
              _s(ServiceId.phpFpm),
            ],
            modPhp: null,
            want: StackLabel.lamp,
          ),
          (
            name: 'apache + mariadb + mod_php',
            services: [_s(ServiceId.apache), _s(ServiceId.mariadb)],
            modPhp: true,
            want: StackLabel.lamp,
          ),
          (
            name: 'apache + mariadb, mod_php unknown',
            services: [_s(ServiceId.apache), _s(ServiceId.mariadb)],
            modPhp: null,
            want: null,
          ),
          (
            name: 'apache + mariadb, mod_php false',
            services: [_s(ServiceId.apache), _s(ServiceId.mariadb)],
            modPhp: false,
            want: null,
          ),
          (
            name: 'nginx + postgres + php-fpm',
            services: [
              _s(ServiceId.nginx),
              _s(ServiceId.postgres),
              _s(ServiceId.phpFpm),
            ],
            modPhp: null,
            want: StackLabel.lepp,
          ),
          (
            name: 'nginx + mariadb, mod_php does not count for nginx',
            services: [_s(ServiceId.nginx), _s(ServiceId.mariadb)],
            modPhp: true,
            want: null,
          ),
          (
            name: 'apache + postgres + mod_php',
            services: [_s(ServiceId.apache), _s(ServiceId.postgres)],
            modPhp: true,
            want: StackLabel.lapp,
          ),
          (
            name: 'apache + postgres + php-fpm',
            services: [
              _s(ServiceId.apache),
              _s(ServiceId.postgres),
              _s(ServiceId.phpFpm),
            ],
            modPhp: null,
            want: StackLabel.lapp,
          ),
          (
            name: 'two web servers',
            services: [
              _s(ServiceId.nginx),
              _s(ServiceId.apache),
              _s(ServiceId.mariadb),
              _s(ServiceId.phpFpm),
            ],
            modPhp: null,
            want: null,
          ),
          (
            name: 'two databases',
            services: [
              _s(ServiceId.nginx),
              _s(ServiceId.mariadb),
              _s(ServiceId.postgres),
              _s(ServiceId.phpFpm),
            ],
            modPhp: null,
            want: null,
          ),
          (
            name: 'php-fpm stopped',
            services: [
              _s(ServiceId.nginx),
              _s(ServiceId.mariadb),
              _s(ServiceId.phpFpm, state: ServiceState.stopped),
            ],
            modPhp: null,
            want: null,
          ),
          (
            name: 'database installed only',
            services: [
              _s(ServiceId.nginx),
              _s(ServiceId.mariadb, state: ServiceState.installed),
              _s(ServiceId.phpFpm),
            ],
            modPhp: null,
            want: null,
          ),
          (
            name: 'stopped second web server is not counted',
            services: [
              _s(ServiceId.nginx),
              _s(ServiceId.apache, state: ServiceState.stopped),
              _s(ServiceId.mariadb),
              _s(ServiceId.phpFpm),
            ],
            modPhp: null,
            want: StackLabel.lemp,
          ),
          (
            name: 'php-fpm only in a container',
            services: [
              _s(ServiceId.nginx),
              _s(ServiceId.mariadb),
              _s(ServiceId.phpFpm, container: 'php'),
            ],
            modPhp: null,
            want: null,
          ),
          (
            name: 'database only in a container',
            services: [
              _s(ServiceId.nginx),
              _s(ServiceId.mariadb, container: 'db'),
              _s(ServiceId.phpFpm),
            ],
            modPhp: null,
            want: null,
          ),
          (
            name: 'web server only in a container',
            services: [
              _s(ServiceId.nginx, container: 'edge'),
              _s(ServiceId.mariadb),
              _s(ServiceId.phpFpm),
            ],
            modPhp: null,
            want: null,
          ),
          (
            name: 'a container twin does not make a second web server',
            services: [
              _s(ServiceId.nginx),
              _s(ServiceId.apache, container: 'old'),
              _s(ServiceId.mariadb),
              _s(ServiceId.phpFpm),
            ],
            modPhp: null,
            want: StackLabel.lemp,
          ),
          (name: 'nothing', services: [], modPhp: null, want: null),
        ];
    for (final c in cases) {
      test(c.name, () {
        expect(
          stackLabelFor(_d(c.services), apacheModPhp: c.modPhp),
          c.want,
        );
      });
    }
  });
}
