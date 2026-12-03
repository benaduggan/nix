{ lib, pkgs, ... }:
let
  # Composite post-quantum signatures (ML-DSA44 + Ed25519) only exist in
  # OpenSSH >= 10.4 (ssh-keygen -t mldsa44-ed25519). On older OpenSSH these
  # algorithm names are unknown and sshd refuses to start, so gate everything
  # mldsa-related on the version the system actually builds.
  pqSigs = lib.versionAtLeast pkgs.openssh.version "10.4";
in
{
  # Shared OpenSSH hardening applied across all NixOS hosts.
  # Restricts SSH to tailscale0 whenever the firewall is enabled; individual
  # hosts can override specific settings (e.g. openFirewall = true).
  # Post-quantum host-key/pubkey parts ported from jpetrucciani/nix@1c396a3.
  networking.firewall.interfaces.tailscale0.allowedTCPPorts = [ 22 ];

  services.openssh = {
    openFirewall = lib.mkDefault false;

    # NixOS generates these automatically. The mldsa44-ed25519 composite host
    # key is preferred by clients (listed first in HostKeyAlgorithms), with
    # the ed25519 key kept as fallback for older clients. Existing keys on
    # disk are never removed.
    hostKeys = lib.mkBefore (
      lib.optionals pqSigs [
        {
          path = "/etc/ssh/ssh_host_mldsa44_ed25519_key";
          type = "mldsa44-ed25519";
        }
      ]
      ++ [
        {
          path = "/etc/ssh/ssh_host_ed25519_key";
          type = "ed25519";
        }
      ]
    );

    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitEmptyPasswords = false;
      PermitRootLogin = lib.mkDefault "no";
      X11Forwarding = lib.mkDefault false;
      MaxAuthTries = lib.mkDefault 8;

      # Modern post-quantum hybrid + Curve25519 crypto
      KexAlgorithms = [
        "mlkem768x25519-sha256"
        "sntrup761x25519-sha512"
        "sntrup761x25519-sha512@openssh.com"
        "curve25519-sha256"
        "curve25519-sha256@libssh.org"
      ];
      Ciphers = [
        "chacha20-poly1305@openssh.com"
        "aes256-gcm@openssh.com"
        "aes256-ctr"
      ];
      Macs = [
        "hmac-sha2-512-etm@openssh.com"
        "hmac-sha2-256-etm@openssh.com"
        "umac-128-etm@openssh.com"
      ];

      # Host key authentication: PQ composite first (when the sshd build
      # supports it), then ed25519; no ecdsa-nist / legacy ssh-rsa.
      HostKeyAlgorithms = lib.concatStringsSep "," (
        lib.optionals pqSigs [
          "ssh-mldsa44-ed25519"
          "ssh-mldsa44-ed25519-cert"
        ]
        ++ [
          "ssh-ed25519"
          "ssh-ed25519-cert-v01@openssh.com"
        ]
      );

      # User keys accepted for pubkey auth: PQ composite, ed25519 (+certs),
      # security-key ed25519, and rsa-sha2 as the legacy escape hatch.
      PubkeyAcceptedAlgorithms = lib.concatStringsSep "," (
        lib.optionals pqSigs [
          "ssh-mldsa44-ed25519"
          "ssh-mldsa44-ed25519-cert"
        ]
        ++ [
          "ssh-ed25519"
          "ssh-ed25519-cert-v01@openssh.com"
          "sk-ssh-ed25519@openssh.com"
          "sk-ssh-ed25519-cert-v01@openssh.com"
          "rsa-sha2-512"
          "rsa-sha2-256"
        ]
      );
    };
  };

  # Client side: ^ prepends our post-quantum algorithms to OpenSSH's
  # defaults rather than replacing them, so outbound ssh can still reach
  # the odd legacy host.
  programs.ssh = {
    kexAlgorithms = lib.mkBefore [
      "^mlkem768x25519-sha256"
      "sntrup761x25519-sha512"
      "sntrup761x25519-sha512@openssh.com"
    ];
    hostKeyAlgorithms = lib.mkBefore (
      lib.optionals pqSigs [
        "^ssh-mldsa44-ed25519"
        "ssh-mldsa44-ed25519-cert"
      ]
      ++ [
        "ssh-ed25519"
        "ssh-ed25519-cert-v01@openssh.com"
      ]
    );
    # (This nixpkgs' ssh client module has no `settings` attrset; these are
    # dedicated options that emit global lines into /etc/ssh/ssh_config.)
  };
}
