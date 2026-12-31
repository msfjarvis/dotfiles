# Proposed backup for `git.msfjarvis.dev`

Back up **one recovery point**: stop Forgejo on `wailord`, dump its PostgreSQL database and copy its state while it has no writers, restart it, then send the staged pair to an encrypted Restic repository on `melody`. No public endpoint or database needs to be added. An upload or prune that takes an hour should not mean an hour of downtime.

This follows [Forgejo's backup and restore guide](https://forgejo.org/docs/latest/admin/setup/backup/). The existing cluster-wide PostgreSQL backup to R2 is useful separately, but it does not capture Git refs and objects, uploads or keys at the dump's point in time. Do not combine it with an independently timed file backup or re-enable `forgejo dump`.

## What constitutes a complete snapshot here?

| Source on wailord | What to capture |
| --- | --- |
| Local PostgreSQL database `forgejo`, owned by `forgejo` | A fresh `pg_dump -Fc` of this database, not a copy of the live PostgreSQL data directory. Leave PostgreSQL and its other clients running. |
| `/var/lib/forgejo/` (`services.forgejo.stateDir`) | The whole tree, including `repositories/` (also wikis), bulk storage such as LFS, packages and attachments, queues, indexers and `custom/`. Copy hidden files, modes, ownership and symlinks. The Catppuccin CSS symlink into `/nix/store` is recreated at startup. |
| `/var/lib/forgejo/custom/conf/` (part of the same tree) | The effective `app.ini` **and** its sibling files `secret_key`, `oauth2_jwt_secret` and `internal_token`. The NixOS unit rebuilds `app.ini` at startup from declarative settings and these credentials. `forgejo-secrets.service` silently generates missing or empty key files; newly generated keys do not recover old encrypted values. |
| Disaster recovery inputs | Keep the matching dotfiles revision and `flake.lock`, SOPS recovery identity and access to the repository/password **independently of wailord and this Forgejo**. Record the deployed revision and Forgejo/PostgreSQL versions when taking a backup. |

The current [module](default.nix) disables Forgejo SSH, enables repository indexing and configures no external object store, queue or search service. The [host](../../../systems/aarch64-linux/wailord/default.nix) uses ext4, so this design does not require filesystem snapshots. Before enabling, check the effective `app.ini`, mountpoints and symlink targets against the table without logging credentials. If storage moves outside `stateDir`, include it in the same stopped capture; for S3/Redis/external indexes, arrange the corresponding coordinated backup or documented index rebuild first. Journald logs are not required to restore the forge.

## NixOS integration

The following is a proposed addition to `systems/aarch64-linux/wailord/default.nix` (merge the attributes with the existing ones). It stages a fresh copy on local disk rather than keeping the service down for network I/O. Reserve space for the full tree and dump before enabling. Use a root-only directory **outside** `stateDir`; the dump and rendered INI contain secrets. Initialize the dedicated repository once with `sudo restic-forgejo init` after installing the job; verify `sudo restic-forgejo snapshots` before the first run. Do not initialize over an inaccessible existing repository.

```nix
services.restic.backups.forgejo = let
  forge = config.services.forgejo;
  stage = "/var/lib/forgejo-backup";
  ctl = "${pkgs.systemd}/bin/systemctl";
  marker = "/run/restic-backups-forgejo/restart-forgejo";
  pg = config.services.postgresql.package;
in {
  repository = "rest:https://restic-melody.${tailnetDomain}/forgejo";
  passwordFile = config.sops.secrets.restic_repo_password.path;
  paths = [ stage ];
  timerConfig = { OnCalendar = "*-*-* 03:30:00"; Persistent = true; };
  pruneOpts = [ "--keep-daily 7" "--keep-weekly 4" "--keep-monthly 6" ];
  backupPrepareCommand = ''
    set -eu
    umask 077
    # Do not bring up a forge deliberately stopped for maintenance.
    ${ctl} is-active --quiet forgejo.service
    install -d -m 0700 ${stage}/state
    touch ${marker}
    ${ctl} stop forgejo.service
    ${pkgs.util-linux}/bin/runuser -u ${forge.database.user} -- \
      ${pg}/bin/pg_dump -Fc -d ${forge.database.name} > ${stage}/db.dump
    ${pg}/bin/pg_restore --list ${stage}/db.dump > /dev/null
    ${pkgs.rsync}/bin/rsync -aHAX --numeric-ids --delete --checksum \
      ${forge.stateDir}/ ${stage}/state/
    for file in app.ini secret_key oauth2_jwt_secret internal_token; do
      test -s "${stage}/state/custom/conf/$file"
    done
    printf '%s\n' 'Forgejo ${forge.package.version}' 'PostgreSQL ${pg.version}' \
      "$(readlink -f /run/current-system)" > ${stage}/versions
    ${ctl} start forgejo.service
    rm ${marker}
  '';
  backupCleanupCommand = ''
    set -eu
    if test -e ${marker}; then
      ${ctl} start forgejo.service
      rm ${marker}
    fi
  '';
};
systemd.services.restic-backups-forgejo.serviceConfig = {
  StateDirectory = "forgejo-backup";
  StateDirectoryMode = "0700";
  UMask = "0077";
};
```

The prepare hook must fail the job on **any** error: never upload a partial stage or prune on the strength of one. The cleanup hook is the NixOS unit's `ExecStopPost`, so a failed dump/copy still requests a restart if this job stopped Forgejo. Normal runs restart it **before** Restic touches the network. The private local stage is reused, not a second disaster recovery copy. Do not run a deployment, manual start or another Forgejo writer during capture. Disable the timer and wait for an in-flight job before planned maintenance. A persistent timer can catch up outside the nominal window after a reboot.

## Commissioning and monitoring

- First run: in an agreed maintenance window, start `restic-backups-forgejo.service`; check its journal, that Forgejo is serving requests again, and that `sudo restic-forgejo ls <snapshot-id>` contains both `db.dump` and `state/custom/conf/secret_key`. Record the snapshot ID, deployment revision, disk use and measured outage. If the stopped copy takes too long, pre-seed the stage online and retain the **stopped** final checksum/delete pass; never back up the online pass alone.
- Target: one successful backup per day (up to 24 hours of changes lost at the nominal cadence). Alert on a failed job, an unhealthy forge after the window, and no new **Forgejo** snapshot for 26 hours. Melody's existing exporter watches `pocket-id`, not this repository. Schedule `restic-forgejo check` and periodic data reads (for example, rotate `check --read-data-subset=1/4` through `4/4`); a successful upload is not a restore test.
- Test a failed capture on a disposable host: force the dump or copy to fail after the stop, verify Forgejo comes back, the unit fails and no snapshot appears. Also test an unreachable Melody: the local capture should finish and Forgejo should already be running when upload fails. Restrict the tailnet REST endpoint to intended clients: encryption does not prevent a client with delete access from deleting snapshots. Consider an independently retained copy if that threat matters.

## Restore drill (and actual recovery)

1. Use a fresh, isolated host with the same pinned deployment and compatible PostgreSQL, with the backup timer disabled and Forgejo prevented from starting during provisioning. Keep public ingress, runners, outbound webhooks and mirrors disconnected during a drill. Provide the Restic password and read access to Melody. Select a specific snapshot with `sudo restic-forgejo snapshots`; **restore both parts from that ID** into a private scratch directory, never directly over live files:

   ```sh
   sudo install -d -m 0700 /var/tmp/forgejo-restore
   # Set SNAPSHOT to the ID selected above.
   sudo restic-forgejo restore "${SNAPSHOT:?select a snapshot ID}" --target /var/tmp/forgejo-restore
   ```

2. With Forgejo stopped, locate `var/lib/forgejo-backup/` under the restore target. Check the dump listing with `pg_restore --list` and all four configuration files for nonzero size. Copy `state/` with `rsync -aHAX` into an **empty** `/var/lib/forgejo/`, preserving ownership and permissions; verify the restored files are accessible to the provisioned Forgejo user. If numeric IDs changed, map ownership to the target's users/groups. Do not overlay a newer state tree, reuse a database with tables in it, or let NixOS generate replacement secrets before restoring the originals.
3. Provision the `forgejo` PostgreSQL role and an empty `forgejo` database owned by it (NixOS normally does this). From a privileged shell, use `runuser -u forgejo -- pg_restore --exit-on-error --single-transaction --no-owner -d forgejo < /var/tmp/forgejo-restore/var/lib/forgejo-backup/db.dump`. The shell opens the root-only dump, not the database user. On production recovery, preserve the displaced data separately until validation is complete.
4. Start Forgejo with the restored credentials and pinned config. NixOS regenerates the INI and Git hooks in `preStart`. Check startup logs; log in with an existing account (including 2FA if configured); clone a known repository over HTTP and compare its commit ID, open a known issue and download a known attachment or LFS object. Exercise a stored credential against a safe test target if available. Check code/issue search; Forgejo can rebuild missing issue indexes via `/admin/monitor/cron` and missing repository indexes on startup. SSH key regeneration is unnecessary for this HTTP-only deployment.
5. Record the snapshot ID, elapsed recovery time and any failures. Only after validation reconnect traffic and enable the timer. Remove the plaintext restore scratch copy when done. Repeat the drill quarterly and after storage, secret-handling or major version changes.
