{ pkgs, ... }:
{
  # Shared OpenSSH hardening for nix-darwin hosts.
  # macOS's /etc/ssh/sshd_config includes /etc/ssh/sshd_config.d/* by default;
  # 050-hardening.conf sorts before Apple's 100-macos.conf (first-match-wins).
  environment.etc."ssh/sshd_config.d/050-hardening.conf".text = ''
    PasswordAuthentication no
    KbdInteractiveAuthentication no
    PermitEmptyPasswords no
    PermitRootLogin no
    MaxAuthTries 8
    # Post-quantum hybrid KEX + modern ciphers (ported from
    # jpetrucciani/nix@1c396a3). Requires a recent macOS sshd (mlkem768
    # landed in Apple OpenSSH in late 2025 OS updates).
    KexAlgorithms mlkem768x25519-sha256,sntrup761x25519-sha512,sntrup761x25519-sha512@openssh.com
    Ciphers chacha20-poly1305@openssh.com,aes256-gcm@openssh.com
    Macs hmac-sha2-512-etm@openssh.com,hmac-sha2-256-etm@openssh.com,umac-128-etm@openssh.com
  '';

  # Outbound ssh: override Apple's ssh_config chain (crypto.conf /
  # 100-macos.conf), which prepends ^ecdh-sha2-nistp256. ^ keeps the rest
  # of the defaults while putting PQ algorithms first.
  environment.etc."ssh/ssh_config.d/00-pq.conf".text = ''
    KexAlgorithms ^mlkem768x25519-sha256,sntrup761x25519-sha512,sntrup761x25519-sha512@openssh.com
  '';

  # Apple's OpenSSH has no ML-DSA support, so a Mac using it can neither
  # verify ssh-mldsa44-ed25519 host keys nor auth with mldsa user keys.
  # Put nixpkgs' openssh on PATH (ahead of /usr/bin/ssh) so interactive
  # ssh/scp get full PQ signatures — this is jpetrucciani's
  # `package = if isDarwin then pkgs.openssh else null` equivalent. nixpkgs
  # openssh uses the same /etc/ssh paths, so the ssh_config.d drop-in above
  # still applies. The *server* stays Apple's launchd sshd (its
  # sshd_config.d drop-ins are Apple-compatible; Apple sshd has PQ kex but
  # not mldsa host keys).
  environment.systemPackages = with pkgs; [ openssh ];
}
