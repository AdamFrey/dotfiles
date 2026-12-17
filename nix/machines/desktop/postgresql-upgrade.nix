# Temporary. This module adds the upgrade-pg-cluster script for the move
# from PostgreSQL 17 to 18. Remove this module after the upgrade.
#
# The script is the one from the NixOS manual, with three changes:
#   - The new cluster gets the extensions of the current cluster.
#   - initdb copies the checksum setting of the current cluster.
#     PostgreSQL 18 turns checksums on by default, and pg_upgrade refuses
#     a mismatch.
#   - pg_upgrade starts the new server with the preload libraries of the
#     current cluster. The vchord extension of immich needs this.
#
# Run as root. Do a dry run first:
#   upgrade-pg-cluster --check
#   upgrade-pg-cluster
#
# If the real run fails, delete /var/lib/postgresql/18 before you run the
# script again. pg_upgrade cannot use a new cluster that it changed.
#
# The script uses copy mode. Do not give it --link. Copy mode keeps the
# old data directory usable, so you can go back to PostgreSQL 17.
{ config, lib, pkgs, ... }:

let
  cfg = config.services.postgresql;

  newPostgres = pkgs.postgresql_18.withPackages cfg.extensions;

  # The services that use the database. They must stop before the upgrade.
  databaseClients = [
    "immich-server"
    "immich-machine-learning"
    "miniflux"
    "linkwarden"
    "linkwarden-worker"
  ];

  # The setting can be a list or a comma-separated string.
  preloadSetting = cfg.settings.shared_preload_libraries or "";
  preloadLibraries =
    if lib.isList preloadSetting
    then lib.concatStringsSep "," preloadSetting
    else preloadSetting;

  preloadOption = lib.optionalString (preloadLibraries != "")
    "-c shared_preload_libraries=${preloadLibraries}";
in
{
  assertions = [{
    assertion = cfg.package.psqlSchema != newPostgres.psqlSchema;
    message = ''
      The cluster already runs PostgreSQL ${cfg.package.psqlSchema}.
      Remove machines/desktop/postgresql-upgrade.nix.
    '';
  }];

  environment.systemPackages = [
    (pkgs.writeShellScriptBin "upgrade-pg-cluster" ''
      set -euxo pipefail

      if [ "$(id -u)" -ne 0 ]; then
        echo "Run this script as root." >&2
        exit 1
      fi

      OLDDATA=${cfg.dataDir}
      OLDBIN=${cfg.finalPackage}/bin
      NEWDATA=/var/lib/postgresql/${newPostgres.psqlSchema}
      NEWBIN=${newPostgres}/bin

      systemctl stop ${lib.escapeShellArgs databaseClients}
      systemctl stop postgresql

      # A checksum version of 0 means that checksums are off.
      checksumVersion=$("$OLDBIN/pg_controldata" -D "$OLDDATA" \
        | ${pkgs.gawk}/bin/awk -F: '/Data page checksum version/ { gsub(/ /, "", $2); print $2 }')
      if [ "$checksumVersion" = "0" ]; then
        checksumArg=--no-data-checksums
      else
        checksumArg=--data-checksums
      fi

      # A dry run makes the new cluster. The real run then uses it again.
      if [ ! -e "$NEWDATA/PG_VERSION" ]; then
        install -d -m 0700 -o postgres -g postgres "$NEWDATA"
        ${pkgs.sudo}/bin/sudo -u postgres "$NEWBIN/initdb" -D "$NEWDATA" \
          "$checksumArg" ${lib.escapeShellArgs cfg.initdbArgs}
      fi

      # pg_upgrade writes its logs into the current directory.
      cd "$NEWDATA"
      ${pkgs.sudo}/bin/sudo -u postgres "$NEWBIN/pg_upgrade" \
        --old-datadir "$OLDDATA" --new-datadir "$NEWDATA" \
        --old-bindir "$OLDBIN" --new-bindir "$NEWBIN" \
        --old-options ${lib.escapeShellArg preloadOption} \
        --new-options ${lib.escapeShellArg preloadOption} \
        "$@"
    '')
  ];
}
