# Back up and restore `git.msfjarvis.dev`

On `wailord`, start the [Forgejo backup service](../../../systems/aarch64-linux/wailord/forgejo-backup.nix) for each backup. It has **no timer**. If another job triggers backups, have it start this systemd service and check the result, not run `restic-forgejo backup` directly: only the service runs the stop/dump/restart hooks.

```sh
sudo systemctl start restic-backups-forgejo.service
sudo journalctl -u restic-backups-forgejo.service -n 50
sudo systemctl is-active forgejo.service
sudo restic-forgejo snapshots
```

## What the service does

1. `ExecStartPre` checks the config and credential files, then checks that Forgejo is running. If it is already stopped for maintenance, the backup fails without starting Forgejo. Otherwise the hook records that it owes Forgejo a restart and stops it synchronously.
2. With no Forgejo writers, the hook dumps the `forgejo` PostgreSQL database to `/var/lib/forgejo-backup/db.dump` and checks that `pg_restore` can read the archive listing. PostgreSQL and its other clients stay up. Reserve local disk space for one dump, not a second copy of all repositories.
3. Restic sends the dump **and `/var/lib/forgejo` in the same snapshot** to the dedicated encrypted repository on `melody`. It retains 7 daily, 4 weekly and 6 monthly snapshots. Forgejo stays offline during the dump, upload and retention work. Do not start it manually or deploy during this window.
4. `ExecStopPost` starts Forgejo if the pre-hook claimed the restart, then removes the plaintext dump. This runs after success, preparation or upload failure, timeout, or a manual stop of the backup job. A failed backup is still a failed systemd job; a restart attempt is not a health check. Check the service status and HTTP endpoint afterward.

This follows [Forgejo's backup and restore guide](https://forgejo.org/docs/latest/admin/setup/backup/). Wailord's separate PostgreSQL-to-R2 backup cannot guarantee that Git refs, uploads and database records correspond to the same point in time.

## What must survive host loss

- The state tree includes `repositories/` (including wikis), local bulk storage such as LFS and attachments, queues, indexers and `custom/`. The [Forgejo module](default.nix) disables SSH and configures no external object store, queue or search engine. If paths or storage backends change, update the backup before relying on it; Restic archives symlinks, not the data behind external targets. The Catppuccin CSS symlink is recreated at startup.
- Preserve `custom/conf/app.ini` **and** its sibling files `secret_key`, `oauth2_jwt_secret` and `internal_token`. NixOS rebuilds `app.ini` from declarative settings and the credentials. Letting `forgejo-secrets.service` generate fresh values cannot recover old encrypted credentials.
- Keep the matching dotfiles revision and `flake.lock`, SOPS recovery identity and access to the Restic repository/password independently of wailord and this Forgejo. Record the deployed revision with the snapshot ID before upgrades.

## Commission the backup

Initialize the dedicated repository once with `sudo restic-forgejo init` after deploying. Verify access with `sudo restic-forgejo snapshots` before taking the forge offline. Do not initialize over an inaccessible existing repository.

Measure the first backup in a maintenance window. Check `sudo restic-forgejo ls <snapshot-id>` for both `db.dump` and `custom/conf/secret_key`. Alert on backup job failures, failed Forgejo restarts and snapshot age relative to your chosen backup cadence. Nothing triggers a run automatically. Melody's current exporter watches `pocket-id`, not this repository. Run `restic-forgejo check` periodically, including data reads; a successful upload alone does not test recovery. Restrict the tailnet REST endpoint to intended clients: encryption does not prevent deletion by a client with delete access.

On a disposable deployment, test a failed dump after the stop, an unreachable repository, and cancellation during upload. In each case verify Forgejo returns; for dump/upload errors verify the backup unit fails. Also try starting the backup with Forgejo already stopped: it must stay stopped.

## Restore drill (and actual recovery)

1. Use a fresh isolated host with the same pinned deployment and compatible PostgreSQL. Prevent Forgejo from starting during provisioning. During a drill disconnect public ingress, runners, outbound webhooks and mirrors. Select a specific snapshot using `sudo restic-forgejo snapshots`; restore both components from that ID, never directly over live files:

   ```sh
   sudo install -d -m 0700 /var/tmp/forgejo-restore
   sudo restic-forgejo restore "${SNAPSHOT:?select a snapshot ID}" --target /var/tmp/forgejo-restore
   ```

2. Under the restore target, check `var/lib/forgejo-backup/db.dump` with `pg_restore --list` and verify all four files in `var/lib/forgejo/custom/conf/` are nonempty. With Forgejo stopped, copy the restored `var/lib/forgejo/` tree with `rsync -aHAX` into an **empty** `/var/lib/forgejo/`. Preserve permissions and map ownership to the provisioned users/groups if IDs have changed. Preserve displaced production data separately until validation is complete.
3. Provision the `forgejo` PostgreSQL role and an empty `forgejo` database owned by it. From a root shell, run `runuser -u forgejo -- pg_restore --exit-on-error --single-transaction --no-owner -d forgejo < /var/tmp/forgejo-restore/var/lib/forgejo-backup/db.dump`. The shell opens the root-only dump, not the database user.
4. Start Forgejo. NixOS regenerates the INI and Git hooks in `preStart`. Check startup logs; sign in with an existing account (including 2FA if configured); clone a known repository over HTTP and compare its commit ID; open an issue and download a known attachment or LFS object. Check issue and code search. Missing issue indexes can be rebuilt via `/admin/monitor/cron`; missing repository indexes rebuild on startup. This HTTP-only deployment does not need SSH key regeneration.
5. Record the snapshot ID, elapsed recovery time and failures. Reconnect production traffic only after validation. Remove the plaintext restore scratch copy when done. Repeat the drill quarterly and after storage, secret-handling or major version changes.
