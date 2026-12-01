import 'package:kelola/domain/services/service_catalog.dart';
import 'package:kelola/domain/services/service_detection.dart';

/// M53: the classic web stack a host runs, named from what is already cached.
enum StackLabel {
  lamp('LAMP'),
  lemp('LEMP'),
  lepp('LEPP'),
  lapp('LAPP');

  const StackLabel(this.text);
  final String text;
}

/// The label for [d], or null. Counts only host services that are running
/// (a container never makes a label). A label needs exactly one web server,
/// exactly one database and a PHP part:
///
/// - nginx + MariaDB/MySQL + PHP-FPM: LEMP
/// - Apache + MariaDB/MySQL + PHP: LAMP
/// - nginx + PostgreSQL + PHP-FPM: LEPP
/// - Apache + PostgreSQL + PHP: LAPP
///
/// For Apache the PHP part is a running PHP-FPM or [apacheModPhp] == true
/// (null means not read, not satisfied). nginx needs PHP-FPM.
StackLabel? stackLabelFor(ServiceDetection d, {bool? apacheModPhp}) {
  final running = [
    for (final s in d.services)
      if (!s.inContainer && s.state == ServiceState.running) s.id,
  ];
  final webs = running
      .where((i) => descriptorFor(i).family == ServiceFamily.web)
      .toList();
  final dbs = running
      .where((i) => descriptorFor(i).family == ServiceFamily.database)
      .toList();
  if (webs.length != 1 || dbs.length != 1) {
    return null;
  }
  final fpm = running.contains(ServiceId.phpFpm);
  final web = webs.single;
  final db = dbs.single;
  final postgres = db == ServiceId.postgres;
  if (web == ServiceId.nginx) {
    if (!fpm) {
      return null;
    }
    return postgres ? StackLabel.lepp : StackLabel.lemp;
  }
  if (web == ServiceId.apache) {
    if (!fpm && apacheModPhp != true) {
      return null;
    }
    return postgres ? StackLabel.lapp : StackLabel.lamp;
  }
  return null;
}
