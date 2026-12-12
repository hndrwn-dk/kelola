import 'package:flutter_test/flutter_test.dart';
import 'package:kelola/domain/sudo/sudoers_install_script.dart';
import 'package:kelola/domain/sudo/web_sudoers_grant.dart';

/// Scripts Kelola sends to a host must use LF only. A `\r` from a Windows
/// checkout or build would break `sh` and the sudoers line checks. Runs on
/// every OS, so Linux CI guards a Windows-built release too.
void main() {
  test('binary trust shell has no carriage return', () {
    final script = webBinaryTrustShell(['/usr/sbin/nginx', '/usr/bin/php']);
    expect(script, isNot(contains('\r')));
    expect(script, contains('\n'));
  });

  test('sudoers install script has no carriage return', () {
    final script = buildSudoersInstallScript(
      content: 'ops ALL=(root) NOPASSWD: /usr/bin/systemctl restart nginx\n',
      user: 'ops',
      journalGroup: true,
    );
    expect(script, isNot(contains('\r')));
    expect(script, contains('\n'));
  });
}
