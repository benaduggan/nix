let
  constants = import ../constants.nix;
  k = constants.agePqKeysRec;

  homeServer = [ k.homeServer ];
  vaultwarden = [ k.homeServer k.arden k.lake ];
  beast = [ k.homeServer k.beast ];
  digdugdev = [ k.homeServer constants.digdugdevAgePqKey ];
in
{
  # home server
  "grafana.age".publicKeys = homeServer;
  "harmonia.age".publicKeys = homeServer;
  "home-caddy.age".publicKeys = homeServer;
  "home-self-runner.age".publicKeys = homeServer;

  # vaultwarden (master + standbys)
  "vaultwarden.age".publicKeys = vaultwarden;

  # beast
  "beast-self-runner.age".publicKeys = beast;
  "immich.age".publicKeys = beast;
  "immich-restic.age".publicKeys = beast;

  # AI / apps stack (home server)
  "n8n.age".publicKeys = homeServer;
  "executor.age".publicKeys = homeServer;
  "obsidian-mcp.age".publicKeys = homeServer;
  "obsidian-autocommit-ntfy.age".publicKeys = homeServer;
  "pebble-webhook-secret.age".publicKeys = homeServer;
  "hermes-webhook-secret.age".publicKeys = homeServer;
  "hermes-pooka.age".publicKeys = homeServer;
  "terminus.age".publicKeys = homeServer;
  "recipes.age".publicKeys = homeServer;

  # digdugdev
  "board.age".publicKeys = digdugdev;
  "caddy.age".publicKeys = digdugdev;
}
