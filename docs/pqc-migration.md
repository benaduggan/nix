# Post-Quantum Cryptography Migration Plan

Follow-up checklist for hardening this repo and fleet beyond the OpenSSH PQ transport/host-key changes.

## 1. Migrate `agenix` Secrets to Native PQ `age` Keys (`age1pq1...`)

Because this repo is public, every `.age` file in git history encrypted to classical `ssh-ed25519` keys is permanently exposed to Harvest Now, Decrypt Later (HNDL). Re-encrypting protects future secret values; rotating the underlying credentials invalidates values already in git history.

### Key Migration Steps

- [ ] Confirm pinned `age` is `>= 1.3` (`nix eval --raw .#packages.x86_64-linux.age.version`).
- [ ] Generate a native hybrid PQ (`ML-KEM-768 + X25519`) identity on each host that decrypts secrets (and on your admin workstations):
  ```bash
  sudo install -d -m 700 /etc/agenix
  sudo age-keygen -pq -o /etc/agenix/identity.txt
  sudo chmod 600 /etc/agenix/identity.txt
  ```
- [ ] Back up the recovery/admin PQ identity offline (e.g., Vaultwarden or encrypted offline backup).
- [ ] Update `age.identityPaths` in `modules/nixos-base.nix` to include `/etc/agenix/identity.txt` (and set `age.ageBin = "${pkgs.age}/bin/age";` if needed).
- [ ] Deploy the config update so all hosts can decrypt with the new identity before removing classical recipients.
- [ ] Replace all `ssh-ed25519` public keys in `secrets/secrets.nix` with the new `age1pq1...` recipients (do **not** leave any classical recipient attached, or the file remains classically decryptable).
- [ ] Re-encrypt all secrets with `agenix -r` using `age >= 1.3`.
- [ ] Verify every NixOS host activates cleanly using only the PQ identity, then remove `/home/bduggan/.ssh/id_ed25519` from `age.identityPaths`.
- [ ] _(Optional defense-in-depth)_ Move `secrets/` into a separate private flake input so future ciphertexts aren't stored in a public repo at all.

### Secret Rotation Checklist (Do After PQ Rekeying)

#### Priority 1 — External / High Blast Radius

- [ ] `secrets/caddy.age` — DigitalOcean DNS API token and Caddy auth credentials
- [ ] `secrets/vaultwarden.age` — Vaultwarden admin token / SMTP / env secrets
- [ ] `secrets/harmonia.age` — Harmonia Nix binary cache signing key (also update the public key in `constants.nix`)
- [ ] `secrets/litellm.age` — External LLM provider API keys / master key
- [ ] `secrets/hermes-pooka.age` — External API tokens / sandbox secrets
- [ ] `secrets/recipes.age` — External API keys / app secrets
- [ ] `secrets/home-self-runner.age` — GitHub Actions runner token / PAT (if long-lived)
- [ ] `secrets/beast-self-runner.age` — GitHub Actions runner token / PAT (if long-lived)

#### Priority 2 — Tailnet / Self-Hosted Services

- [ ] `secrets/grafana.age`
- [ ] `secrets/n8n.age`
- [ ] `secrets/openwebui.age`
- [ ] `secrets/executor.age`
- [ ] `secrets/obsidian-mcp.age`
- [ ] `secrets/terminus.age`
- [ ] `secrets/hermes-webui.age`
- [ ] `secrets/pebble-webhook-secret.age`
- [ ] `secrets/hermes-webhook-secret.age`
- [ ] `secrets/ntfy.age` (if present/active)

#### Priority 3 — Low Impact

- [ ] `secrets/board.age`
- [ ] `secrets/ondeck-vars.age`

## 2. Migrate SSH User Keys to `mldsa44-ed25519`

All entries in `constants.nix` (`authorizedKeysRec` and `digdugdevKey`) are currently classical `ssh-ed25519`.

- [ ] Generate a hybrid PQ SSH key per machine (requires OpenSSH `>= 10.6`):
  ```bash
  ssh-keygen -t mldsa44-ed25519 -f ~/.ssh/id_mldsa44_ed25519
  ```
- [ ] Add the new `ssh-mldsa44-ed25519` public keys alongside existing keys in `constants.nix` and deploy across all hosts.
- [ ] Test SSH logins between all hosts using the new keys (note: Apple's macOS `sshd` only supports classical auth keys, so keep an `ed25519` key for logging _into_ Macs).
- [ ] Remove legacy `rsa-sha2-512` / `rsa-sha2-256` from `extraPubkeyAlgs` in `modules/openssh.nix` once confirmed unused.
- [ ] Rotate the `digdugdev` blog deploy key (`machines/digdugdev/configuration.nix`) when the CI runner supports OpenSSH `>= 10.6`.
- [ ] Update `generators/do-builder/configuration.nix` to import `(import ../../modules/openssh.nix).nixos` instead of its inline `services.openssh` block.

## 3. Verify Tailscale PQ WireGuard (`ML-KEM-768`)

Tailscale v1.106.3+ negotiates hybrid `ML-KEM-768` WireGuard handshakes automatically when both peers support it.

- [ ] Verify all NixOS hosts are running Tailscale `>= 1.106.3` (`tailscale version`).
- [ ] Verify macOS (`paper`, `magic-mbp`) and mobile Tailscale clients are updated to `>= 1.106.3`.
