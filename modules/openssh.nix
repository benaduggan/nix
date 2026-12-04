let
  csv = builtins.concatStringsSep ",";
  prepend = xs: [ "^${builtins.head xs}" ] ++ builtins.tail xs;

  pqKex = [
    "mlkem768x25519-sha256"
    "sntrup761x25519-sha512"
    "sntrup761x25519-sha512@openssh.com"
  ];
  ciphers = [
    "chacha20-poly1305@openssh.com"
    "aes256-gcm@openssh.com"
  ];
  macs = [
    "hmac-sha2-512-etm@openssh.com"
    "hmac-sha2-256-etm@openssh.com"
    "umac-128-etm@openssh.com"
  ];
  ed25519Algs = [
    "ssh-ed25519"
    "ssh-ed25519-cert-v01@openssh.com"
  ];
  extraPubkeyAlgs = [
    "sk-ssh-ed25519@openssh.com"
    "sk-ssh-ed25519-cert-v01@openssh.com"
    "rsa-sha2-512"
    "rsa-sha2-256"
  ];

  sshdAuth = {
    PasswordAuthentication = false;
    KbdInteractiveAuthentication = false;
    PermitEmptyPasswords = false;
    PermitRootLogin = "no";
    MaxAuthTries = 8;
  };

  renderSshdOpt = k: v:
    "${k} ${if builtins.isBool v then (if v then "yes" else "no") else toString v}";

  clientIdentityConfig = ''
    Host github.com
      IdentityFile ~/.ssh/id_ed25519

    Host *
      IdentityFile ~/.ssh/id_mldsa44_ed25519
      IdentityFile ~/.ssh/id_ed25519
  '';
in
{
  nixos = { lib, pkgs, ... }:
    let
      pqSigs = lib.versionAtLeast pkgs.openssh.version "10.6";
      pqSigAlgs = lib.optionals pqSigs [
        "ssh-mldsa44-ed25519"
        "ssh-mldsa44-ed25519-cert"
      ];
      hostKeyAlgs = pqSigAlgs ++ ed25519Algs;
    in
    {
      networking.firewall.interfaces.tailscale0.allowedTCPPorts = [ 22 ];

      services.openssh = {
        openFirewall = lib.mkDefault false;

        hostKeys =
          lib.optionals pqSigs
            [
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
          ];

        settings = sshdAuth // {
          PermitRootLogin = lib.mkDefault sshdAuth.PermitRootLogin;
          MaxAuthTries = lib.mkDefault sshdAuth.MaxAuthTries;
          X11Forwarding = lib.mkDefault false;
          KexAlgorithms = pqKex;
          Ciphers = ciphers;
          Macs = macs;
          HostKeyAlgorithms = csv hostKeyAlgs;
          PubkeyAcceptedAlgorithms = csv (hostKeyAlgs ++ extraPubkeyAlgs);
        };
      };

      programs.ssh = {
        kexAlgorithms = lib.mkBefore (prepend pqKex);
        hostKeyAlgorithms = lib.mkBefore (prepend hostKeyAlgs);
        extraConfig = clientIdentityConfig;
      };
    };

  darwin = { lib, pkgs, ... }: {
    # Sorts before Apple's 100-macos.conf; stays compatible with Apple's launchd sshd.
    environment.etc."ssh/sshd_config.d/050-hardening.conf".text =
      lib.concatStringsSep "\n"
        (
          lib.mapAttrsToList renderSshdOpt (
            sshdAuth // {
              KexAlgorithms = csv pqKex;
              Ciphers = csv ciphers;
              Macs = csv macs;
              HostKeyAlgorithms = csv ed25519Algs;
              PubkeyAcceptedAlgorithms = csv (ed25519Algs ++ extraPubkeyAlgs);
            }
          )
        ) + "\n";

    # Overrides Apple's ^ecdh-sha2-nistp256 prepend; omits ML-DSA so /usr/bin/ssh still parses it.
    environment.etc."ssh/ssh_config.d/00-pq.conf".text = ''
      KexAlgorithms ${csv (prepend pqKex)}
      ${clientIdentityConfig}'';

    # Shadows Apple's /usr/bin/ssh so outbound ssh/scp gets ML-DSA support.
    environment.systemPackages = [ pkgs.openssh ];
  };
}
