// Per-host outcomes of the M60.2 handoff steps. The enum names are stored
// (bundle `rollout` map, `handoff_events.result`), so never rename a value.

/// Old phone: adding the new phone's key to a host (spec §3.7).
enum RolloutResult {
  added,
  alreadyPresent,
  symlink,
  notWritable,
  readOnlyHost,
  failed,
  skipped,
  unreachable,
}

/// New phone: a real key login to a host with the new key (spec §3.10).
enum VerifyResult { verified, authFailed, unreachable, hostKeyMismatch }

/// New phone: removing the old phone's key from a host (spec §3.11).
enum RevokeResult {
  revoked,
  notPresent,
  symlink,
  notWritable,
  refusedNoNewKey,

  /// The old key is only there behind options (e.g. `from="…" <key>`):
  /// nothing was changed; the user removes it by hand.
  oldKeyHasOptions,
  failed,

  /// Never sent: the pool refuses a destructive probe on a read-only host.
  readOnlyHost,

  /// No connection, or it timed out. Nothing is known to have changed.
  unreachable,

  /// The host's key differs from the pin. Never sent; the user checks it on
  /// the host-key-changed screen.
  hostKeyMismatch,
}
