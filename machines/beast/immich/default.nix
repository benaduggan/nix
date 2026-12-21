{ common, config, lib, pkgs, ... }:
let
  immichVersion = "v4.0.0";
  valkeyImage = "docker.io/valkey/valkey:9@sha256:3add1a336a920ea54770a001ab6feb3da5fceea96a40373a3a2cd469b815f0b7";
  postgresImage = "ghcr.io/immich-app/postgres:19-vectorchord1.5.0@sha256:863f1c5e9c787db7f8f3e3317eec2207d64d56e4798ef66b5cc7462f11e5cef4";

  uploadLocation = "/mnt/massive/photos/immich";
  dbDataLocation = "/var/lib/immich/postgres";
  serverCacheLocation = "/var/cache/immich/server";
  mlCacheLocation = "/var/cache/immich/ml";

  mkNetworkDep = name: {
    ${name} = {
      after = [ "podman-network-immich.service" ];
      requires = [ "podman-network-immich.service" ];
    };
  };
in
{
  age.secrets.immich = {
    file = ../../../secrets/immich.age;
    mode = "400";
    owner = "root";
    group = "root";
  };

  environment.systemPackages = with pkgs; [
    immich-go
  ];

  systemd.tmpfiles.rules = [
    # 0755 allows the container's postgres user (UID 999) to traverse into
    # /var/lib/postgresql/data/19 (which Postgres itself locks down to 0700).
    "d /var/lib/immich 0755 root root -"
    "d ${dbDataLocation} 0755 root root -"
    "d /var/cache/immich 0755 root root -"
    "d ${serverCacheLocation} 0755 root root -"
    "d ${mlCacheLocation} 0755 root root -"
    "d ${uploadLocation} 0755 ${common.username} users -"
  ];

  virtualisation.containers.registries.settings = {
    unqualified-search-registries = [ "docker.io" ];
  };

  virtualisation.oci-containers = {
    backend = "podman";

    containers = {
      immich-postgres = {
        image = postgresImage;
        volumes = [
          "${dbDataLocation}:/var/lib/postgresql/data"
        ];
        environment = {
          POSTGRES_USER = "postgres";
          POSTGRES_DB = "immich";
          POSTGRES_INITDB_ARGS = "--data-checksums";
        };
        environmentFiles = [ config.age.secrets.immich.path ];
        extraOptions = [
          "--network=immich"
          "--network-alias=database"
          "--shm-size=128m"
        ];
      };

      immich-valkey = {
        image = valkeyImage;
        extraOptions = [
          "--network=immich"
          "--network-alias=redis"
        ];
      };

      immich-machine-learning = {
        image = "ghcr.io/immich-app/immich-machine-learning:${immichVersion}";
        volumes = [
          "${mlCacheLocation}:/cache"
        ];
        environment = {
          TZ = "America/Denver";
        };
        extraOptions = [
          "--network=immich"
          "--network-alias=immich-machine-learning"
        ];
      };

      immich-server = {
        image = "ghcr.io/immich-app/immich-server:${immichVersion}";
        dependsOn = [
          "immich-postgres"
          "immich-valkey"
          "immich-machine-learning"
        ];
        ports = [
          "${toString common.ports.immich}:2283"
        ];
        volumes = [
          "${uploadLocation}:/data"
          "${serverCacheLocation}:/cache"
          "${pkgs.tzdata}/share/zoneinfo/America/Denver:/etc/localtime:ro"
        ];
        environment = {
          TZ = "America/Denver";
          DB_HOSTNAME = "database";
          DB_PORT = "5432";
          DB_USERNAME = "postgres";
          DB_DATABASE_NAME = "immich";
          REDIS_HOSTNAME = "redis";
          IMMICH_MACHINE_LEARNING_URL = "http://immich-machine-learning:3003";
        };
        environmentFiles = [ config.age.secrets.immich.path ];
        extraOptions = [
          "--network=immich"
        ];
      };
    };
  };

  systemd.services =
    lib.mkMerge [
      {
        podman-network-immich = {
          description = "Create the Podman network for Immich";
          wantedBy = [ "multi-user.target" ];
          after = [ "network-online.target" ];
          wants = [ "network-online.target" ];
          path = [ pkgs.podman ];
          script = ''
            podman network exists immich || podman network create immich
          '';
          serviceConfig = {
            Type = "oneshot";
            RemainAfterExit = true;
          };
        };
      }
      (mkNetworkDep "podman-immich-postgres")
      (mkNetworkDep "podman-immich-valkey")
      (mkNetworkDep "podman-immich-machine-learning")
      (mkNetworkDep "podman-immich-server")
      {
        podman-immich-server.unitConfig.RequiresMountsFor = [ "/mnt/massive" ];
      }
    ];
}
