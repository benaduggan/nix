{ lib, ... }:
let
  # Prevent caddy-security's wildcard .digdug.dev auth cookies from leaking to
  # non-auth upstream backends (e.g. padre/pi-memes, n8n, books, vault).
  stripAuthCookies = ''
    header_up Cookie "(^((access_token|AUTHP_[A-Z0-9_]+)=[^;]*;? ?)+|; ?(access_token|AUTHP_[A-Z0-9_]+)=[^;]*)" ""
  '';

  mkProxy = target: {
    extraConfig = ''
      ${proxySecurityHeaders}
      reverse_proxy ${target} {
        ${stripAuthCookies}
      }
    '';
  };

  mkRecipesVhost = { authPolicy, upstream }: {
    extraConfig = ''
      encode zstd gzip
      ${securityHeaders}

      # Allow ONLY read-only GET/HEAD requests for locked-down public share links,
      # scoped share photos, and static assets without Google auth.
      @public_share {
        method GET HEAD
        path /share/* /api/share-media/* /assets/* /icons/* /manifest.json /favicon.svg /robots.txt
      }

      handle @public_share {
        reverse_proxy ${upstream} {
          ${stripAuthCookies}
        }
      }

      handle {
        authorize with ${authPolicy}
        reverse_proxy ${upstream}
      }
    '';
  };

  securityHeaders = ''
    header {
      X-Content-Type-Options nosniff
      X-Frame-Options DENY
      Referrer-Policy strict-origin-when-cross-origin
    }
  '';

  proxySecurityHeaders = ''
    header {
      X-Content-Type-Options nosniff
      X-Frame-Options SAMEORIGIN
      Referrer-Policy strict-origin-when-cross-origin
    }
  '';

  # Simple reverse proxy passthroughs
  proxyHosts = lib.mapAttrs' (sub: target: lib.nameValuePair "${sub}.digdug.dev" (mkProxy target)) {
    # Push Notifications & Automations
    ntfy = "home-server-1:9090";
    mcp = "home-server-1:4788";
    trmnl = "home-server-1:2300";

    # Content Hosting
    audio = "beast:8000";
    books = "beast:8083";
    padre = "pi-memes:42617";

    # Home Assistants
    "arden.ha" = "arden:8123";
    "lake.ha" = "bduggan-desktop:8123";
    "fishers.ha" = "home-server-1:8123";
  };
in
{
  services.caddy.virtualHosts = proxyHosts // {
    "digdug.dev".extraConfig = ''
      root * /var/www/digdug.dev
      file_server
      encode gzip
      ${securityHeaders}
    '';

    "java.digdug.dev".extraConfig = ''
      root * /var/www/java
      ${proxySecurityHeaders}
      file_server
    '';

    "n8n.digdug.dev".extraConfig = ''
      ${proxySecurityHeaders}

      @webhooks path /webhook/* /webhook-test/*
      handle @webhooks {
        reverse_proxy home-server-1:5678 {
          ${stripAuthCookies}
        }
      }

      handle {
        authorize with admin_auth
        reverse_proxy home-server-1:5678 {
          ${stripAuthCookies}
        }
      }
    '';

    "remi-bday.digdug.dev".extraConfig = ''
      root * /var/www/remi-bday
      encode zstd gzip
      ${securityHeaders}
      file_server
    '';

    "assets.digdug.dev".extraConfig = ''
      root * /var/www/tldr
      encode zstd gzip
      header {
        Access-Control-Allow-Origin "*"
        Access-Control-Allow-Methods "GET, HEAD, OPTIONS"
        Access-Control-Allow-Headers "*"
      }
      @options method OPTIONS
      respond @options 204
      file_server
    '';

    "pebble.digdug.dev".extraConfig = ''
      @transcript path /transcript
      handle @transcript {
        reverse_proxy home-server-1:8765 {
          ${stripAuthCookies}
        }
      }

      # Brian's Pebble Index app, served by the pi-memes node on the tailnet.
      # handle_path strips the /padre/webhook prefix so the app can serve from its own root.
      handle_path /padre/webhook* {
        reverse_proxy pi-memes:8091 {
          ${stripAuthCookies}
        }
      }
    '';

    "http://board.digdug.dev".extraConfig = ''
      header {
        Cache-Control "no-cache, no-store, must-revalidate"
      }
      root * /var/www/board
      file_server
    '';

    "sec-board.digdug.dev".extraConfig = ''
      authorize with google_auth

      header {
        Cache-Control "no-cache, no-store, must-revalidate"
      }

      handle /upload* {
        reverse_proxy localhost:8787
      }

      handle {
        root * /var/www/board
        file_server
      }
    '';

    "recipes.digdug.dev" = mkRecipesVhost {
      authPolicy = "recipes_auth";
      upstream = "home-server-1:3110";
    };

    "recipes.williamson.digdug.dev" = mkRecipesVhost {
      authPolicy = "williamson_recipes_auth";
      upstream = "home-server-1:3111";
    };
  };
}
