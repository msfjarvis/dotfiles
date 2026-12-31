{
  config,
  lib,
  namespace,
  pkgs,
  ...
}:
let
  forge = config.services.forgejo;
  pg = config.services.postgresql.package;
  ctl = lib.getExe' config.systemd.package "systemctl";
  backupDir = "/var/lib/forgejo-backup";
  dump = "${backupDir}/db.dump";
  restartMarker = "/run/restic-backups-forgejo/restart-forgejo";
in
{
  services.restic.backups.forgejo = {
    initialize = true;
    repository = "rest:https://restic-melody.${lib.${namespace}.tailnetDomain}/forgejo";
    passwordFile = config.sops.secrets.restic_repo_password.path;
    timerConfig = null;
    paths = [
      forge.stateDir
      dump
    ];
    pruneOpts = [
      "--keep-daily 7"
      "--keep-weekly 4"
      "--keep-monthly 6"
    ];

    backupPrepareCommand = ''
      set -eu
      for file in app.ini secret_key oauth2_jwt_secret internal_token; do
        test -s "${forge.customDir}/conf/$file"
      done
      ${ctl} is-active --quiet forgejo.service
      # Claim the restart before stopping so cancellation cannot strand the forge.
      touch ${restartMarker}
      ${ctl} stop forgejo.service
      ${pkgs.util-linux}/bin/runuser -u ${forge.database.user} -- \
        ${lib.getExe' pg "pg_dump"} -Fc -d ${forge.database.name} > ${dump}
      ${lib.getExe' pg "pg_restore"} --list ${dump} > /dev/null
    '';
    # NixOS runs this in ExecStopPost, including after a failed ExecStartPre.
    backupCleanupCommand = ''
      set -eu
      if test -e ${restartMarker}; then
        ${ctl} start forgejo.service
      fi
      rm -f ${dump}
    '';
  };

  systemd.tmpfiles.rules = [ "d ${backupDir} 0700 root root - -" ];

  systemd.services.restic-backups-forgejo.serviceConfig = {
    UMask = "0077";
    # Bound downtime if the remote repository hangs.
    TimeoutStartSec = "2h";
  };
}
