String containerEngineBin(String engine) {
  return engine == 'podman' ? 'podman' : 'docker';
}

/// Exec channels are not login shells, so PAM never sets this. Rootless
/// Podman then misses containers the same user can see in a terminal.
const podmanUserSession = r'''
uid=$(id -u)
if [ -z "${XDG_RUNTIME_DIR:-}" ] && [ -d "/run/user/$uid" ]; then
  export XDG_RUNTIME_DIR="/run/user/$uid"
fi
if [ -z "${DBUS_SESSION_BUS_ADDRESS:-}" ] && [ -n "${XDG_RUNTIME_DIR:-}" ] && [ -S "$XDG_RUNTIME_DIR/bus" ]; then
  export DBUS_SESSION_BUS_ADDRESS="unix:path=$XDG_RUNTIME_DIR/bus"
fi
''';

/// Runs one attempt: stdout streams through, stderr is kept in `$err`.
const _attempt = r'''
attempt() { { err=$("$@" 2>&1 >&3); } 3>&1; }
''';

/// Docker has one daemon, so sudo only helps when this user cannot reach it.
/// Any other failure is Docker's answer: report it and do not repeat the
/// command as root.
const _dockerRun = r'''
run() {
  attempt "$bin" "$@" && return 0
  rc=$?
  first=$err
  case "$first" in
    *"connect to the "[Dd]"ocker"*) ;;
    *) printf '%s\n' "$first" >&2; return $rc ;;
  esac
  attempt sudo -n "$bin" "$@" && return 0
  rc=$?
  case "$first" in
    *"ermission denied while trying to connect"*) first=$err ;;
  esac
  case "$err" in
    sudo:*) printf '%s\n' "$first" >&2 ;;
    *) printf '%s\n' "$err" >&2 ;;
  esac
  return $rc
}
''';

/// Podman keeps a store per user, so "no such container" only means "not in
/// this one". Tries the user store, then the root socket when this user can
/// read it (group membership only opens the socket, the client still has to be
/// pointed at it), then `sudo -n`. When all fail, the first store that knew
/// the container has the error worth showing.
const _podmanRun = r'''
note() {
  [ -z "$first" ] || return 0
  case "$err" in
    *"o such "*|*"o container with"*|*"ermission denied"*|*"onnect to Podman"*) ;;
    *) first=$err ;;
  esac
}
run() {
  first=
  attempt "$bin" "$@" && return 0
  note
  sock=/run/podman/podman.sock
  if [ -S "$sock" ] && [ -r "$sock" ]; then
    attempt "$bin" --remote --url "unix://$sock" "$@" && return 0
    note
  fi
  attempt sudo -n "$bin" "$@" && return 0
  rc=$?
  printf '%s\n' "${first:-$err}" >&2
  return $rc
}
''';

/// Run [args] on docker or podman. Non-sudo first (rootless / docker group /
/// readable podman socket), then `sudo -n` where that can help.
String containerEngineCommand({
  required String engine,
  required String args,
}) => containerEngineScript(engine: engine, body: 'run $args');

/// Run [body], which calls the engine through `run`.
String containerEngineScript({
  required String engine,
  required String body,
}) {
  final podman = engine == 'podman';
  return '''
LC_ALL=C
${podman ? podmanUserSession : ''}
bin=\$(command -v ${containerEngineBin(engine)} || true)
if [ -z "\$bin" ]; then echo missing engine; exit 1; fi
$_attempt${podman ? _podmanRun : _dockerRun}
$body
''';
}
