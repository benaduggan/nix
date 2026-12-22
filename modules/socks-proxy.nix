{ common, config, lib, ... }:
{
  config = lib.mkIf config.services._3proxy.enable {
    assertions = [
      {
        assertion = common.tailnetIp != null;
        message = "services._3proxy requires common.tailnetIp to be set for ${common.machineName}";
      }
    ];

    services._3proxy.services = lib.mkDefault [{
      type = "socks";
      bindAddress = common.tailnetIp;
      bindPort = 1080;
      auth = [ "none" ];
    }];

    systemd.services."3proxy" = {
      after = [ "tailscaled.service" ];
      requires = [ "tailscaled.service" ];
      serviceConfig.RestartSec = "5s";
    };
  };
}
