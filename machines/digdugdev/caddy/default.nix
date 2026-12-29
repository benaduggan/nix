{ common, config, ... }:
{
  imports = [
    ./auth.nix
    ./public.nix
    ./vault.nix
  ];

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
    environmentFile = config.age.secrets.caddy.path;
    package = common.jacobiLegacy._zaddy {
      plugins = p: [
        p.caddy-security
      ];
      vendorHash = "sha256-EGqgen+cV1Awpfqpu80uzjQRsAf+D96//UVSPD0xV4w=";
    };
  };
}
