{ common, config, lib, pkgs, ... }:
let
  # Flip to true once /mnt/8tb has been switched to the new ext4 UUID and mounted.
  enable8tbBackup = true;

  # Flip to true when ready to back up movies + tv (~760 GiB+) to the 2 TB Windows drive.
  enableDesktopMediaBackup = false;

  immichUploadLocation = "/mnt/massive/photos/immich";

  desktopHost = "100.126.55.117";
  desktopUser = "benad";
  desktopSshOptions = [
    "sftp.command='${pkgs.openssh}/bin/ssh ${desktopUser}@${desktopHost} -i /home/${common.username}/.ssh/id_ed25519 -o BatchMode=yes -o ConnectTimeout=10 -s sftp'"
  ];

  # Exit 1..254 from ExecCondition causes systemd to cleanly skip the run
  # (not mark it failed) when the Windows desktop is asleep/offline.
  checkDesktopSsh = pkgs.writeShellScript "check-desktop-ssh" ''
    exec ${pkgs.coreutils}/bin/timeout 3 ${pkgs.bash}/bin/bash -c 'exec 3<>/dev/tcp/${desktopHost}/22'
  '';

  commonResticBackup = {
    initialize = true;
    passwordFile = config.age.secrets.immichRestic.path;
    pruneOpts = [
      "--keep-daily 7"
      "--keep-weekly 4"
      "--keep-monthly 6"
    ];
  };

  immichBackupBase = commonResticBackup // {
    paths = [ immichUploadLocation ];
    exclude = [
      "${immichUploadLocation}/thumbs"
      "${immichUploadLocation}/encoded-video"
    ];
  };
in
{
  age.secrets.immichRestic = {
    file = ../../secrets/immich-restic.age;
    mode = "400";
    owner = "root";
    group = "root";
  };

  environment.systemPackages = [ pkgs.restic ];

  programs.ssh.knownHosts.${desktopHost}.publicKey =
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIMpu6tuf2UD530Nsqwmw6ZfqcwyrnpE58gwH0Z7lRnCm";

  services.restic.backups = {
    immich = lib.mkIf enable8tbBackup (immichBackupBase // {
      repository = "/mnt/8tb/backups/immich";
      timerConfig = {
        OnCalendar = "03:30";
        Persistent = true;
      };
    });

    massive-media = lib.mkIf enable8tbBackup (commonResticBackup // {
      repository = "/mnt/8tb/backups/massive-media";
      paths = [
        "/mnt/massive/books"
        "/mnt/massive/movies"
        "/mnt/massive/tv"
        # Add "/mnt/massive/lake-backup" here once reviewed.
      ];
      timerConfig = {
        OnCalendar = "04:30";
        Persistent = true;
      };
    });

    misc = lib.mkIf enable8tbBackup (commonResticBackup // {
      repository = "/mnt/8tb/backups/misc";
      paths = [ "/mnt/massive/misc-backup" ];
      timerConfig = {
        OnCalendar = "05:30";
        Persistent = true;
      };
    });

    immich-desktop = immichBackupBase // {
      repository = "sftp:${desktopUser}@${desktopHost}:/F:/restic-backups/immich";
      extraOptions = desktopSshOptions;
      timerConfig = {
        OnCalendar = "12,17:00";
        Persistent = false;
      };
    };

    books-desktop = commonResticBackup // {
      repository = "sftp:${desktopUser}@${desktopHost}:/F:/restic-backups/books";
      paths = [ "/mnt/massive/books" ];
      extraOptions = desktopSshOptions;
      timerConfig = {
        OnCalendar = "12,17:30";
        Persistent = false;
      };
    };

    massive-media-desktop = lib.mkIf enableDesktopMediaBackup (commonResticBackup // {
      repository = "sftp:${desktopUser}@${desktopHost}:/F:/restic-backups/massive-media";
      paths = [
        "/mnt/massive/movies"
        "/mnt/massive/tv"
      ];
      extraOptions = desktopSshOptions;
      timerConfig = {
        OnCalendar = "12,17:45";
        Persistent = false;
      };
    });
  };

  systemd.services = lib.mkMerge [
    {
      restic-backups-immich-desktop = {
        unitConfig.RequiresMountsFor = [ "/mnt/massive" ];
        serviceConfig.ExecCondition = checkDesktopSsh;
      };
      restic-backups-books-desktop = {
        unitConfig.RequiresMountsFor = [ "/mnt/massive" ];
        serviceConfig.ExecCondition = checkDesktopSsh;
      };
    }
    (lib.mkIf enableDesktopMediaBackup {
      restic-backups-massive-media-desktop = {
        unitConfig.RequiresMountsFor = [ "/mnt/massive" ];
        serviceConfig.ExecCondition = checkDesktopSsh;
      };
    })
    (lib.mkIf enable8tbBackup {
      restic-backups-immich.unitConfig.RequiresMountsFor = [
        "/mnt/massive"
        "/mnt/8tb"
      ];
      restic-backups-massive-media.unitConfig.RequiresMountsFor = [
        "/mnt/massive"
        "/mnt/8tb"
      ];
      restic-backups-misc.unitConfig.RequiresMountsFor = [
        "/mnt/massive"
        "/mnt/8tb"
      ];
    })
  ];
}
