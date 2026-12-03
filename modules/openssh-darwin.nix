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
}
