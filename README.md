# Kelola

Agentless Linux administration from a phone. If the host runs `sshd`, Kelola can reach it. No agent or daemon is installed on the server: Kelola only adds its public key, plus optional sudo rules and an encrypted vault file when you turn those on.

Kelola is a Flutter client (Android and iOS) from Tursina Labs. It SSHs in with a hardware-backed key, discovers what the machine is, and exposes admin as structured screens — not a terminal with a coat of paint.

**Target hosts:** homelab boxes, VPS, cloud VMs, small on-prem fleets. Any distro with OpenSSH.

**Not (v1):** a monitoring product, an Ansible replacement, a multi-user team tool, or a cloud account. There is no Tursina backend and no telemetry.

Kelola has **LLM incident assist** (Explain / Summarise / Propose): explicit, redacted, and previewed. The Command sheet has **local autocomplete** from per-host history and a static corpus. The terminal never calls a model.

## How it works

1. The phone generates an ECDSA P-256 key in **Android StrongBox** or **iOS Secure Enclave**. The private key is non-exportable; signing is biometric-gated.
2. Enrollment shows a QR code and an `authorized_keys` line. You paste that on the host by any means — USB, another SSH session, a console — and no network from the phone is required. Or let Kelola install the key with the host password once; the password is not stored, and Kelola checks that key login works before it is done.
3. First connect pins the host key (TOFU). A mismatch is a hard block.
4. One batched SSH command discovers OS, init, package manager, firewall, and journal access (`HostFacts`). The dashboard then shows load, memory, disk, and failed units.
5. Every command is a typed **Probe** (`read` / `mutate` / `destructive`), dispatched through a session pool, and written to a local audit log. Root login is refused.

One hardware key per phone, reused for every host. That is intentional.

## What works today

| Area | Status |
|---|---|
| Hardware SSH identity (StrongBox / Secure Enclave) | Working on physical Android |
| Host inventory, notes, recents, search, ssh_config import, jump host | Working |
| Enrollment QR + TOFU host-key pinning | Working |
| HostFacts + dashboard | Working against Ubuntu/OpenSSH |
| systemd units (list/detail/start/stop/restart) | Working; OpenRC lists without crashing |
| journald logs (filter, grep, older page, follow) | Working |
| Disk (`df` + `du`), processes, containers (start/stop/restart/logs), SFTP files | Working |
| Local audit log (write-before-exec, JSON copy) | Working |
| Read-only host switch | Enforced at the SSH dispatcher |
| Fleet health grid (read-only) | Working; Play builds cap free fleet at 3 hosts |
| Assist (Explain / Summarise / Propose) | Working; terminal never calls a model |
| Command history + local autocomplete | Working; no LLM path |
| Tunnels (SSH local port forward) | Working; Play builds gate behind a one-time unlock |
| Snippets, home widget, OS shortcuts | Working; multi-host snippet runs are Pro on Play builds |
| Terminal (PTY), agent forwarding (per host, off by default), SSH user certificates | Working |
| Session logs (7–90 day retention, bookmarks), host and tag env vars | Working |
| Kelola sudo rules (`/etc/sudoers.d/kelola`, set up once with the sudo password) | Working |
| Encrypted vault sync (file free; LAN and host SFTP are Pro on Play builds) | Working; Argon2id + AES-256-GCM, no device key in the vault |
| App lock | Working |
| Kubernetes, through the host's `kubectl`, `k3s kubectl` or `oc` | Working; workloads, networking, storage, config names, security findings. See [Kubernetes coverage](#kubernetes-coverage) |
| OpenShift cluster health and Argo CD applications | Read-only |
| Service lenses: nginx and Apache httpd (vhosts, certificate expiry, error log, status codes, config-tested reload) | Working; detection feeds a dashboard STACK section and fleet service filter pills |

## Kubernetes coverage

Kelola covers a chosen set of Kubernetes objects, not the whole API. "View"
means a list or a detail screen. Everything runs through the CLI already on
the host.

| Object | View | Change |
|---|---|---|
| Deployment, StatefulSet | List, describe, events, usage, logs, YAML, rollout history | Restart, scale by one, apply YAML, delete |
| DaemonSet | List, describe, events, usage, logs, YAML, rollout history | Restart, apply YAML, delete |
| Pod | List, describe, events, usage, logs, YAML | One-shot exec, apply YAML, delete |
| Job | List, describe, events, usage, logs, YAML | Apply YAML, delete |
| CronJob | List, describe, events, usage, YAML; logs are on its Jobs | Apply YAML, delete |
| Service (ClusterIP, headless, NodePort, LoadBalancer, ExternalName) | List, ports, endpoints | Port-forward a TCP port (Pro on Play builds) |
| Resource requests, limits, probes, privileged containers | Findings per workload ¹ | No |
| PersistentVolume, PersistentVolumeClaim | List, detail, and which pods mount a claim ¹ | No |
| ConfigMap, Secret | Counts, and references that point to a missing one ¹; values never leave the host | No |
| NetworkPolicy | How many namespaces have one, and which have none | No |
| ServiceAccount, ClusterRoleBinding | Count, and who has cluster-admin | No |
| Node | Ready state, version, pressure | No |
| Event | Recent warnings across the cluster | No |
| OpenShift ClusterVersion, ClusterOperator, MachineConfigPool, CSR | Health | No |
| Argo CD Application | Sync and health | No |

¹ Needs the login's own kubeconfig. The optional read-only account does not
read pod specs, so Kelola shows these as not checked.

Restarting a whole namespace, one workload at a time, is Pro on Play builds.
Delete and apply ask for the object's name and a fresh biometric check. Logs
are the last 80 lines.

**Not supported yet:** Ingress and IngressClass, Gateway API, OpenShift Route,
HorizontalPodAutoscaler, PodDisruptionBudget, ReplicaSet as its own list,
ResourceQuota, LimitRange, StorageClass, Role, RoleBinding and ClusterRole,
other custom resources, creating or deleting a namespace, cordon and drain,
rollback, running a CronJob now, interactive exec, live log streaming, and
Helm releases.

## Screenshots

<p>
<img src="docs/screenshots/0_host_inventory.png" width="180" alt="Hosts inventory with attention buckets">
<img src="docs/screenshots/1_host_dashboard.png" width="180" alt="Host dashboard with load memory disk and tools">
<img src="docs/screenshots/2_fleets.png" width="180" alt="Fleet health grid and host sheet">
<img src="docs/screenshots/3_ai_llm_supports.png" width="180" alt="Assist LLM provider settings">
<img src="docs/screenshots/4_incident_explain.png" width="180" alt="Incident explain with structured LLM sections">
<img src="docs/screenshots/5_logs.png" width="180" alt="Logs with journal scope filters and LIVE">
<img src="docs/screenshots/6_containers.png" width="180" alt="Containers list with stacks and actions">
<img src="docs/screenshots/7_service_cta.png" width="180" alt="Service detail with mutate actions">
</p>

## Host requirements

| Need | Notes |
|---|---|
| `sshd` | Already on every Linux distro |
| Public key in `~/.ssh/authorized_keys` | One line from the enrollment screen |
| A non-root sudoer | Kelola will not log in as `root` |
| Passwordless sudo (optional) | Required for mutate actions. Kelola can set up scoped `NOPASSWD` rules in `/etc/sudoers.d/kelola` for you; it asks for the sudo password once for that and does not store it |
| `systemd-journal` group (optional) | Sudo-free log reads. Enable Kelola sudo adds the login to it with the same password |

From the phone, use the host's **LAN or public IP**. `10.0.2.2` is emulator-only.

If the phone cannot route to the host, pick another inventory host as the
**jump host** (OpenSSH `ProxyJump`). The phone SSHs to the jump and opens a
TCP pipe to the real host — the jump does not hold the key. A VPS or a
forwarded port is enough. An OS-level Tailscale or WireGuard app on the
phone also works; Kelola uses those system routes. Kelola does not install
a VPN.

## Run

Flutter 3.47 / Dart 3.13. A physical device is required for StrongBox; the iOS simulator falls back to a software key and labels it.

```sh
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter test
flutter run
```

Package id: `com.tursinalabs.kelola`.

## Layout

```
lib/
  domain/          probes, HostFacts, units, risk, ssh_config import
  data/keystore/   platform channel to StrongBox / Secure Enclave
  data/ssh/        DER converter, dartssh2 identity, session pool, TOFU
  data/db/         Drift: hosts, facts, pins, recents, audit
  presentation/    screens and design-system widgets
android/           HardwareSignerPlugin.kt
ios/               HardwareSignerPlugin.swift
test/              parser fixtures for Ubuntu, Debian, Rocky, Alpine
readiness/         product spec and milestone plan
```

## Security notes

- Key-only logins. A password is used once, only to install the key (then key login is verified) or to set up Kelola's sudo rules, and is never stored.
- Cipher/KEX allowlist is modern-only (ChaCha20, AES-GCM, AES-CTR, curve25519, ECDH P-256). No SHA-1, no CBC.
- Stopping `sshd` or a network unit requires typing the host alias.
- Private keys never appear in logs, backups, vault files, or the UI. Vault sync moves inventory to a new phone, but the new phone's key still has to be enrolled on each host.
- App data is excluded from Android cloud backup and device transfer.
- Report vulnerabilities privately. See [SECURITY.md](SECURITY.md).

## Support

Kelola is free and open source, with no accounts and no telemetry. Source and
debug builds unlock every feature. Play builds gate tunnels, unlimited fleet
hosts, multi-host snippets, and LAN/SFTP vault sync behind a one-time unlock; later items in that bundle ship to the same
purchase at no further cost. If it saves you time, you can support development:

[![ko-fi](https://ko-fi.com/img/githubbutton_sm.svg)](https://ko-fi.com/hendrawandaryonokarso)

## License

Apache License 2.0. See [LICENSE](LICENSE). The name and icon are covered by [TRADEMARKS.md](TRADEMARKS.md).
