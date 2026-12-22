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
      vendorHash = "sha256-PGLZlIoa3oThwdHf515BahfKsIAccfbnZyB0Nce3rPM=";
    };

    # Tailnet-only wildcard (*.ts.digdug.dev -> 100.89.0.69 via DO DNS-01)
    virtualHosts."*.ts.digdug.dev".extraConfig = ''
      bind ${common.tailnetIp}
      tls {
        dns digitalocean {env.DO_AUTH_TOKEN}
      }

      ${routeHandlers}

      handle {
        abort
      }
    '';
  };
}
