{ common, config, lib, ... }:
let
  home = common.tailscaleIp.homeServer;
  beast = common.tailscaleIp.beast;

  # Tailnet-only routes served under https://<name>.ts.digdug.dev
  routes = {
    pooka = "${home}:9120";
    grafana = "${home}:2342";
    greenhouse = "${home}:7000";
    photos = "${beast}:${toString common.ports.immich}";
  };

  routeHandlers = lib.concatStringsSep "\n" (lib.mapAttrsToList
    (name: target: ''
      @${name} host ${name}.ts.digdug.dev
      handle @${name} {
        reverse_proxy ${target}
      }
    '')
    routes);
in
{
  age.secrets.homeCaddy = {
    file = ../../secrets/home-caddy.age;
    mode = "0400";
    owner = "root";
    group = "root";
  };

  systemd.services.caddy = {
    after = [ "tailscaled.service" ];
    requires = [ "tailscaled.service" ];
    serviceConfig = {
      ProtectSystem = "strict";
      PrivateTmp = true;
      ProtectClock = true;
      ProtectControlGroups = true;
      ProtectHostname = true;
      ProtectKernelLogs = true;
      ProtectKernelModules = true;
      ProtectKernelTunables = true;
      ProtectProc = "invisible";
      ProcSubset = "pid";
      LockPersonality = true;
      MemoryDenyWriteExecute = true;
      RestrictNamespaces = true;
      RestrictRealtime = true;
      RestrictSUIDSGID = true;
      RestrictAddressFamilies = [ "AF_INET" "AF_INET6" "AF_UNIX" ];
      SystemCallArchitectures = "native";
      SystemCallFilter = [ "@system-service" "~@privileged" "~@resources" ];
    };
  };

  services.caddy = {
    enable = true;
    inherit (common) email;
    environmentFile = config.age.secrets.homeCaddy.path;
    package = common.jacobiLegacy._zaddy {
      plugins = _: [
        {
          name = "github.com/caddy-dns/digitalocean";
          version = "04bde2867106aa1b44c2f9da41a285fa02e629c5";
        }
      ];
      vendorHash = "sha256-VoT8+B5jySRYyRV0SWjtkLUl7cF6x4mxsGLdFc9Zsr8=";
    };

    virtualHosts = {
      # Tailnet-only wildcard (*.ts.digdug.dev -> 100.89.0.69 via DO DNS-01)
      "*.ts.digdug.dev".extraConfig = ''
        bind ${common.tailnetIp}
        tls {
          dns digitalocean {env.DO_AUTH_TOKEN}
        }

        ${routeHandlers}

        handle {
          abort
        }
      '';

      # Write-only Loki push proxy on a dedicated port so untrusted/edge hosts
      # (e.g. digdugdev) can ship logs without reaching port 443 (*.ts.digdug.dev)
      # or unauthenticated Loki query/admin APIs on :3100.
      "http://:${toString common.ports.loki_ingest}".extraConfig = ''
        bind ${common.tailnetIp}

        @loki_push {
          method POST
          path /loki/api/v1/push
        }

        handle @loki_push {
          request_body {
            max_size 4MB
          }
          reverse_proxy 127.0.0.1:${toString common.ports.loki}
        }

        handle {
          respond 403
        }
      '';
    };
  };
}
