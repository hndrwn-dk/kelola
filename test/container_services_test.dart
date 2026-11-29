import 'package:flutter_test/flutter_test.dart';
import 'package:kelola/domain/services/container_services.dart';
import 'package:kelola/domain/services/service_catalog.dart';

void main() {
  ServiceId? id(String image, [String command = '']) =>
      serviceIdForContainer(image: image, command: command);

  test('php fpm images are phpFpm, apache images stay apache', () {
    expect(id('php:8.3-fpm'), ServiceId.phpFpm);
    expect(id('docker.io/library/php:8.3-fpm-alpine'), ServiceId.phpFpm);
    expect(id('app', 'php-fpm'), ServiceId.phpFpm);
    expect(id('php:8.3-apache'), ServiceId.apache);
    expect(id('mariadb:11.4'), ServiceId.mariadb);
    expect(id('php:8.3-cli'), isNull);
  });
}
