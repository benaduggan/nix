let
  # Prevent caddy-security's wildcard .digdug.dev auth cookies from leaking to
  # Vaultwarden backends.
  stripAuthCookies = ''
    header_up Cookie "(^((access_token|AUTHP_[A-Z0-9_]+)=[^;]*;? ?)+|; ?(access_token|AUTHP_[A-Z0-9_]+)=[^;]*)" ""
  '';

  failoverProxy = ''
    reverse_proxy home-server-1:8000 bduggan-desktop:8222 arden:8222 {
      ${stripAuthCookies}
      lb_policy first
      fail_duration 30s
      max_fails 1
      lb_try_duration 5s
      lb_try_interval 250ms
      health_uri /alive
      health_interval 10s
      health_timeout 3s
    }
  '';

  primaryProxy = ''
    reverse_proxy home-server-1:8000 {
      ${stripAuthCookies}
      fail_duration 30s
      max_fails 1
      health_uri /alive
      health_interval 10s
      health_timeout 3s
      transport http {
        dial_timeout 3s
      }
    }
  '';
in
{
  services.caddy.virtualHosts."vault.digdug.dev".extraConfig = ''
    header {
      X-Content-Type-Options nosniff
      X-Frame-Options SAMEORIGIN
      Referrer-Policy strict-origin-when-cross-origin
    }

    @admin path /admin*
    handle @admin {
      authorize with admin_auth
      ${primaryProxy}
    }

    # Standbys serve reads and the minimum POST endpoints required to
    # authenticate. All other non-read requests stay pinned to the
    # primary so a standby can never acknowledge a vault mutation that
    # would be lost during restore or failback.
    @vaultFailoverRead {
      method GET HEAD OPTIONS
    }

    @vaultFailoverLogin {
      method POST
      path /identity/connect/token /identity/accounts/prelogin /identity/accounts/prelogin/password /api/accounts/prelogin /api/two-factor/send-email-login
    }

    handle @vaultFailoverRead {
      ${failoverProxy}
    }

    handle @vaultFailoverLogin {
      ${failoverProxy}
    }

    handle {
      ${primaryProxy}
    }

    handle_errors {
      header Content-Type application/json
      respond `{ "message": "Vaultwarden is currently read-only because the primary server is unavailable. Your changes were not saved.", "error": "vaultwarden_read_only_failover", "error_description": "Vaultwarden is currently read-only because the primary server is unavailable. Your changes were not saved.", "object": "error" }` 503
    }
  '';
}
