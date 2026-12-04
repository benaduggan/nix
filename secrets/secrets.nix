let
  constants = import ../constants.nix;
in
{
  # home server
  "grafana.age".publicKeys = constants.ageKeys;
  "harmonia.age".publicKeys = constants.ageKeys;
  "vaultwarden.age".publicKeys = constants.ageKeys;
  "ondeck-vars.age".publicKeys = constants.ageKeys;
  "home-self-runner.age".publicKeys = constants.ageKeys;
  "beast-self-runner.age".publicKeys = constants.ageKeys;

  # litellm
  "litellm.age".publicKeys = constants.ageKeys;
  "openwebui.age".publicKeys = constants.ageKeys;

  # n8n
  "n8n.age".publicKeys = constants.ageKeys;
  "executor.age".publicKeys = constants.ageKeys;
  "obsidian-mcp.age".publicKeys = constants.ageKeys;

  # digdugdev
  "board.age".publicKeys = constants.ageKeys ++ [ constants.digdugdevKey ];
  "caddy.age".publicKeys = constants.ageKeys ++ [ constants.digdugdevKey ];

  # ntfy
  "ntfy.age".publicKeys = constants.ageKeys;

  # Pebble Index webhook and local Hermes webhook adapter
  "pebble-webhook-secret.age".publicKeys = constants.ageKeys;
  "hermes-webhook-secret.age".publicKeys = constants.ageKeys;

  # hermes-webui container login password & pooka sandbox env secrets
  "hermes-webui.age".publicKeys = constants.ageKeys;
  "hermes-pooka.age".publicKeys = constants.ageKeys;
  "terminus.age".publicKeys = constants.ageKeys;
  "recipes.age".publicKeys = constants.ageKeys;
}
