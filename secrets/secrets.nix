let
  constants = import ../constants.nix;
in
{
  # home server
  "grafana.age".publicKeys = constants.authorizedKeys;
  "harmonia.age".publicKeys = constants.authorizedKeys;
  "vaultwarden.age".publicKeys = constants.authorizedKeys;
  "ondeck-vars.age".publicKeys = constants.authorizedKeys;
  "home-self-runner.age".publicKeys = constants.authorizedKeys;
  "beast-self-runner.age".publicKeys = constants.authorizedKeys;

  # litellm
  "litellm.age".publicKeys = constants.authorizedKeys;
  "openwebui.age".publicKeys = constants.authorizedKeys;

  # n8n
  "n8n.age".publicKeys = constants.authorizedKeys;
  "executor.age".publicKeys = constants.authorizedKeys;
  "obsidian-mcp.age".publicKeys = constants.authorizedKeys;

  # digdugdev
  "board.age".publicKeys = constants.authorizedKeys ++ [ constants.digdugdevKey ];
  "caddy.age".publicKeys = constants.authorizedKeys ++ [ constants.digdugdevKey ];

  # ntfy
  "ntfy.age".publicKeys = constants.authorizedKeys;

  # Pebble Index webhook and local Hermes webhook adapter
  "pebble-webhook-secret.age".publicKeys = constants.authorizedKeys;
  "hermes-webhook-secret.age".publicKeys = constants.authorizedKeys;

  # hermes-webui container login password & pooka sandbox env secrets
  "hermes-webui.age".publicKeys = constants.authorizedKeys;
  "hermes-pooka.age".publicKeys = constants.authorizedKeys;
  "terminus.age".publicKeys = constants.authorizedKeys;
  "recipes.age".publicKeys = constants.authorizedKeys;
}
