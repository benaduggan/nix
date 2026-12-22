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
  };

  services.caddy = {
    enable = true;
    inherit (common) email;
    environmentFile = config.age.secrets.caddy.path;
    package = common.jacobiLegacy._zaddy {
      plugins = p: [
        p.caddy-security
      ];
      vendorHash = "sha256-d9S5/yn/6cYWLKMNUwhXnNlZwl5OeeLTGYx0j7ACqCk=";
    };
  };
}
