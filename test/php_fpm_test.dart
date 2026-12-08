import 'package:flutter_test/flutter_test.dart';
import 'package:kelola/domain/services/php_fpm.dart';
import 'package:kelola/domain/services/service_catalog.dart';
import 'package:kelola/domain/services/service_detection.dart';

DetectedService _svc(String? unit, Map<String, String> bins) =>
    DetectedService(
      id: ServiceId.phpFpm,
      state: ServiceState.running,
      unit: unit,
      binaries: bins,
    );

void main() {
  test('isPhpFpmBinaryName', () {
    expect(isPhpFpmBinaryName('php-fpm'), isTrue);
    expect(isPhpFpmBinaryName('php-fpm83'), isTrue);
    expect(isPhpFpmBinaryName('php-fpm8.3'), isTrue);
    expect(isPhpFpmBinaryName('php-fpmX;rm'), isFalse);
    expect(isPhpFpmBinaryName('php-fpm8.3.1'), isFalse);
    expect(isPhpFpmBinaryName('xphp-fpm'), isFalse);
  });

  test('phpFpmVersionTag', () {
    expect(phpFpmVersionTag('php8.3-fpm.service'), '8.3');
    expect(phpFpmVersionTag('php-fpm83'), '83');
    expect(phpFpmVersionTag('php-fpm'), isNull);
    expect(phpFpmVersionTag('php-fpm.service'), isNull);
    expect(phpFpmVersionTag('php-fpm8.3'), '8.3');
  });

  const both = {
    'php-fpm7.4': '/usr/sbin/php-fpm7.4',
    'php-fpm8.3': '/usr/sbin/php-fpm8.3',
  };

  test('phpFpmBinaryFor pairs by version tag', () {
    expect(
      phpFpmBinaryFor(_svc('php8.3-fpm.service', both)),
      '/usr/sbin/php-fpm8.3',
    );
    expect(
      phpFpmBinaryFor(_svc('php-fpm83', {'php-fpm83': '/usr/sbin/php-fpm83'})),
      '/usr/sbin/php-fpm83',
    );
  });

  test('phpFpmBinaryFor: unpaired tag is null, unversioned unit uses the one',
      () {
    expect(
      phpFpmBinaryFor(
        _svc('php9.9-fpm.service', {'php-fpm8.3': '/usr/sbin/php-fpm8.3'}),
      ),
      isNull,
    );
    expect(
      phpFpmBinaryFor(
        _svc('php-fpm.service', {'php-fpm': '/usr/sbin/php-fpm'}),
      ),
      '/usr/sbin/php-fpm',
    );
    expect(phpFpmBinaryFor(_svc(null, both)), isNull);
  });

  test('phpFpmOtherBinaries lists the unpaired ones', () {
    expect(phpFpmOtherBinaries(_svc('php8.3-fpm.service', both)), [
      '/usr/sbin/php-fpm7.4',
    ]);
  });
}
