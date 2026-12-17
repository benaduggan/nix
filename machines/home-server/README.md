# Services

## Vaultwarden

### Features

- daily backups
- supports websockets
- supports emails
- invite only
- paid features (orgs/OTP/etc)
- secret config at `etc/default/vaultwarden`

### how to restore from backup

[official docs](https://github.com/dani-garcia/vaultwarden/wiki/Backing-up-your-vault#restoring-backup-data)

- untar the tar for date you want to restore from
- stop vaultwarden service
- `sudo su`
- cd to the vaultwarden data directory `/var/lib/vaultwarden`
- remove all files in the data directory
- copy the files from the tar to the data directory `cp -r /path/to/backup/* /var/lib/vaultwarden`
- chown the files to the vaultwarden user `chown -R vaultwarden:vaultwarden /var/lib/vaultwarden`
- start the vaultwarden service and verify things are working as expected
- Caddy failover is automatic; no proxy edit is normally required

### automatic failover

The reusable `modules/vaultwarden-replication.nix` module gives a node either a
`master` or `standby` role. Archive directory paths are shared through named
constants so the master destinations and standby storage cannot drift, while
roles, hostnames, ports, and Caddy ordering remain explicit in their host
configurations. `home-server-1` is the master. It atomically ships a rolling
snapshot to `bduggan-desktop` and `arden` every hour, retains timestamped hourly
snapshots for 48 hours, and separately keeps and ships a timestamped long-term
archive once per day. `bduggan-framework` receives the backup files but does not
run Vaultwarden or participate in Caddy failover. It is an optional destination,
so backups continue normally while the laptop is asleep or offline.

Upload failures are best-effort: every destination is attempted even if an
earlier one is unavailable. Required destination failures mark the hourly job
failed for visibility, but do not prevent creation of a fresh daily archive.

Both standbys check their rolling snapshot every five minutes, validate its
SQLite database, and restore it into Vaultwarden on port 8222. Vaultwarden
requires a writable database for WAL, migrations, and normal request handling,
so these are writable emergency copies rather than true read-only replicas.

Caddy on `digdugdev` prefers `home-server-1`, then `bduggan-desktop`, then
`arden`, and automatically moves down that list when a node fails its health
check. The standby web vault shows a persistent warning that it is an emergency
copy. Changes accepted by a standby are local only and will be discarded when
the next master snapshot is restored or traffic fails back to the master.

Failback is automatic once `home-server-1` passes Caddy's health check again.
There is no reverse database sync because the standby cannot accept changes.

Deploy the standby configurations before the master so their upload directories
exist before the first replication run.

## Grafana

Secret config at `etc/default/grafana`

## n8n meeting transcript ingestion

TranscriptTonic webhook to https://n8n.digdug.dev/webhook/abb342bd-72d7-4676-8bce-f36a6786eeeb will put the transcript file in my obsidan vault

### features

- alerting (email)
- greenhouse metrics and alerts
- memory usage alerts

## Obsidian Git sync

`obsidian-autocommit.timer` runs every 15 minutes on the home server. The job fetches GitHub's `main` before auto-committing local vault edits. It fast-forwards when possible, merges clean divergence without rewriting commits, and fails instead of choosing a side when changes overlap. It retries unpushed commits on the next run, even with a clean worktree. It does not stash, reset, clean, or force-push. Syncthing and the server-side vault writers can still edit files independently of Git; this is not a backup or a guarantee against simultaneous edits.

- After deploying, run `sudo systemctl start obsidian-autocommit.service` and inspect `sudo journalctl -u obsidian-autocommit.service -n 50 --no-pager`. The optional ntfy hook below alerts on failures; use an independent heartbeat if you also need to detect outages of the home server.
- Keep Git automation on one host. Keep `.git` out of Syncthing and don't force-push or rewrite the vault's `main` history. Edit a note from one side at a time where possible, especially when a GitHub PR touches a note open on another device.
- On a conflict, stop the timer, make sure the service has finished, and pause other vault writers before manual repair. Copy the checkout (including untracked files and `.git`) to a location outside the synced folder before reconciling; then inspect `git status` and the local/remote history, keep both versions where needed, and resume the timer. Don't bulk-delete Syncthing conflict copies.
- Enable [Syncthing file versioning](https://docs.syncthing.net/users/versioning) where useful. It archives versions replaced by **other** devices, not local edits on that device. Keep a separate versioned backup of the vault and its Git history, outside the synced tree, and test a restore. GitHub history doesn't capture edits that never made it into a commit, or ignored files.

### Enable ntfy failure alerts

1. On the ntfy server, create a dedicated non-admin publisher and grant it only
   write access to the intended topic. With the CLI pointed at the running
   server's auth database, use `ntfy user add obsidian-sync`,
   `ntfy access obsidian-sync YOUR_TOPIC wo`, and
   `ntfy token add obsidian-sync`. The phone subscribes separately with its
   existing read permissions.
2. From `secrets/`, run `agenix -e obsidian-autocommit-ntfy.age` (use an
   authorized identity when editing an existing file). Put the exact topic on the
   first line and the generated `tk_…` token on the second line, as plain values
   without labels or quotes. Add **only the encrypted .age file** to Git before
   rebuilding the flake. Without it, vault sync still works but no ntfy hook
   is installed. Never put the token in Nix config, command arguments, or logs.
3. After deploying, run
   `sudo systemctl start obsidian-autocommit-notify.service` once to test the
   notification without breaking sync. Check the phone and
   `sudo journalctl -u obsidian-autocommit-notify.service -n 30 --no-pager`.

Systemd hands the decrypted credential only to the notification service. It
publishes through the local ntfy listener and sends no filenames or logs. One
successful alert per hour is allowed, including manual tests. Failed deliveries
don't use up the cooldown, so the next failed sync can retry. A powered-off
server or unavailable ntfy instance cannot deliver an alert itself.
