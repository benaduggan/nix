{ common, config, pkgs, modulesPath, lib, ... }:
let
  blogDeployKey = "ssh-mldsa44-ed25519 AAAAE3NzaC1tbGRzYTQ0LWVkMjU1MTkAAAVAmrWNhceJ0F7T8dIarD0Y1TgUr4n1GfJgMW73mtB3Jehcb0X+Y2FCRTHTO1OFGPPctPpU54Z1kdGoZFKN3zQDky/qYhPTISpAKLwDJgI0YIj9Ed55KA4dLB2O/alIgWkf15/MsC/S/+aFxGAVGXQsUZV3Gvz63/VCuRO3g8eCWzA7Td7thcYrT6gZ/yYxBu9mfvvHt/cP2K0CnZRIeYjwPvKeVOkIN+XetkYJ73wE2IXKb/SMVFAmeYbjAxw8Q0FQmYRdf8CySVSzteVK0grTs9B6pSB9ujXZx6TnVjdKKidzb/jw+OXOK88272FXjV4vb6vuuQIHB36mPKvaXYAsjqPmxvwogOWKx1pm9TVGL2QqrClp+q31XlCp+2b1doG/y+YchiMB2yWXpGvlqsgmYoRA4XwBejwxuOODKIrhCl5AqYWIrIbnk49Jg3sx4U+Z3UPM/hdxsWuSvaaOQlzNkmPasNjH7lFtlSHbd+H936YOyq5gRK/PqPtkKrN5hW1ENknhyQgYopk2T8CqPGucnb0DLSZov9CZGZBdVv95d+9HBGswbgepe7/Q5y+B+jV33xhdkNHDXKHYBomdGlUMrMs/i9IqbW3NsXYF3wZn7b4dPrZBZEgNsTRQlWMBWmaRRbGQOWw1qMirC8R9rRzly/keLlag5EuJY57zA69GqaR6HjFzU6VkeS1RjF7t0k3jTPWpwgeEBG3uCcdIgUrRS/IQjOAY+8uHcFTOaAscMqLIsJnCN99XSRguQSs5cXxORE5AGtDFO/vNFQkT2Q9Vo2Q7hrNeGRv/qqqJln+0hwdIOIA63krYBywyyisvLEH7172WvdQu7JrrwPY2myx55BKx537rdwYRN0kQxzM//f2ceL+/zyDzeTC+Kqu5e7Bf+lxau1cnuMSBudNldUlhawuT/qxbfO7TFUIqtIb5O8VlekIeq+kUQiXsdxTRHODebEJWJw6JUATNtVQ/1Paesg92AVuNd96P2zOSnccF3SnrL3a0/aPGOKD4yLHBEi6rdk/dY3fJ+ckH1/zfTjY1SoCMFfQsSSSlA1pXXHr4tnFUFYt6pt/pg+JdAZhK0Y3/27ya+irCaM6/RnxFCyE2kKyhS4Vx0YZU/7NCc7PHepSV7RBgjqgRnY5aYSVJVrmilmQko+qLaP2JilnU9icgpBBga3mutvJcpXpNVdvNHhLBdpIZGRI7SQnxCdCcnHxjIowwxvA2G5EukSAJ/w+10hoRHtFX1oapodGBVakqs+gA7EVq+7fH0ZQshrrNqTSC3LxxkGiT6s2E+3YwDWM96cCwIt33GTKzuPg3hIRA8mSLb1FsgHGEqjbcmooY/zFCmKR5qYcIl8ElF6IQZDT+j7avqAItyAuKMNrJX1fc4pFspGGxe/QN90cOgkqsBXWC9fCNri5f1AGYVYbjxrjd+eZJNGsxQk6/Ss8ddJu7s3vC5qLSEIwct35CyGj3rJNsfLxEjJ8mUtNLZRVr0OwNf8qXc0EpwgLDmZ+aADxX11JhBZXtTsnYSeOFj0DdFwIX8OVQKWVVir5vPBYAjLbmP234+779qLPgzVSGEq+CsJD8iz5V16Er51rCo7MK95nf26a5R3vZuQXI1+DpWwR3jME1uHnWl2FPrObI2THdBWXd/bm+ezauaqJzYUMT1xpVCSkXT8cIWLE0bW7j85NWEABeGflxM8DNeDXXJZrNaM/PfI+YrUtg/tkB4V2fYvcAcVlhvHuYMVjZFpQP890B+u59vRRbrxjVkHXk86GFixfDQSyi5wWVZseZvyERzPSV digdug-deploy";

  quoteBoardSandbox = {
    User = "quote-board";
    Group = "quote-board";
    ProtectSystem = "strict";
    PrivateTmp = true;
    PrivateDevices = true;
    NoNewPrivileges = true;
    ProtectHome = true;
    ProtectClock = true;
    ProtectControlGroups = true;
    ProtectHostname = true;
    ProtectKernelLogs = true;
    ProtectKernelModules = true;
    ProtectKernelTunables = true;
    ProtectProc = "invisible";
    ProcSubset = "pid";
    LockPersonality = true;
    MemoryDenyWriteExecute = true;
    CapabilityBoundingSet = "";
    RestrictNamespaces = true;
    RestrictRealtime = true;
    RestrictSUIDSGID = true;
    RestrictAddressFamilies = [ "AF_INET" "AF_INET6" ];
    SystemCallArchitectures = "native";
    SystemCallFilter = [ "@system-service" "~@privileged" "~@resources" ];
  };
in
{
  imports = lib.optional (builtins.pathExists ./do-userdata.nix) ./do-userdata.nix ++ [
    (modulesPath + "/virtualisation/digital-ocean-config.nix")
    ./caddy
  ];

  networking.hostName = "digdugdev";

  nix = {
    settings.trusted-users = lib.mkForce [ "root" ];
    extraOptions = ''
      max-jobs = auto
      extra-experimental-features = nix-command flakes
    '';
  };

  age.secrets = {
    board = {
      file = ../../secrets/board.age;
      owner = "quote-board";
      group = "quote-board";
    };
    caddy = {
      file = ../../secrets/caddy.age;
      path = "/etc/default/caddy";
      owner = "root";
      group = "root";
      mode = "0400";
    };
  };

  environment.systemPackages = with pkgs; [
    bashInteractive
    coreutils-full
    curl
    jq
    lsof
    moreutils
    nano
    nix
    q
    wget
    yq-go
  ];

  users.extraUsers.bduggan = {
    createHome = true;
    isNormalUser = true;
    home = "/home/bduggan";
    description = "bduggan";
    group = "users";
    extraGroups = [ "wheel" ];
    useDefaultShell = true;
    openssh.authorizedKeys.keys = common.authorizedKeys;
  };

  users.groups.quote-board = { };
  users.extraUsers.quote-board = {
    isSystemUser = true;
    group = "quote-board";
  };

  users.groups.deploy-blog = { };
  users.extraUsers.deploy-blog = {
    isSystemUser = true;
    group = "deploy-blog";
    home = "/var/www/digdug.dev";
    createHome = true;
    homeMode = "755";
    useDefaultShell = true;
    openssh.authorizedKeys.keys = [
      ''command="${pkgs.rrsync}/bin/rrsync -wo /var/www/digdug.dev",restrict ${blogDeployKey}''
    ];
  };


  systemd.tmpfiles.rules = [
    "d /var/www/digdug.dev 0755 deploy-blog deploy-blog -"
    "d /var/www/remi-bday 0755 bduggan users -"
    "d /var/www/board 0755 quote-board quote-board -"
    "d /var/www/board/imgs 0755 quote-board quote-board -"
    "Z /var/www/board/imgs 0755 quote-board quote-board -"
    "f /var/www/board/index.html 0644 quote-board quote-board -"
    "d /var/lib/quote-board 0750 quote-board quote-board -"
    "f /var/lib/quote-board/quotes.txt 0640 quote-board quote-board -"
  ];

  networking.firewall.enable = true;
  networking.firewall.allowedTCPPorts = [ 80 443 ];
  networking.firewall.interfaces.tailscale0.allowedTCPPorts = [ 9002 ];
  security.sudo.wheelNeedsPassword = true;
  services.tailscale.useRoutingFeatures = "none";
  services.tailscale.extraSetFlags = [ ];
  services.vscode-server.enable = false;
  programs.nix-ld.enable = false;
  services.openssh.settings = {
    AllowUsers = [ "bduggan" "deploy-blog" ];
    AllowAgentForwarding = false;
    AllowTcpForwarding = false;
  };
  zramSwap = {
    enable = true;
    memoryPercent = 100;
  };

  programs.command-not-found.enable = false;

  # Cap local journal size as backup retention alongside Alloy -> Loki.
  #services.journald.extraConfig = ''
  # SystemMaxUse=500M
  # MaxRetentionSec=1month
  #'';

  systemd.timers.update-quotes = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnBootSec = "4m";
      OnUnitActiveSec = "4m";
      Unit = "update-quotes.service";
    };
  };

  systemd.services = {
    quote-upload = {
      wantedBy = [ "multi-user.target" ];
      after = [ "network.target" ];
      path = [ pkgs.python3 ];
      script = ''python ${./upload-server.py}'';
      serviceConfig = quoteBoardSandbox // {
        Restart = "on-failure";
        ReadWritePaths = [ "/var/www/board/imgs" ];
        IPAddressDeny = "any";
        IPAddressAllow = "localhost";
      };
    };

    update-quotes = {
      path = [ pkgs.coreutils pkgs.gawk pkgs.gnused pkgs.curlMinimal ];
      script = ''
        set -euo pipefail
        shopt -s nullglob

        HTML_OUTPUT_PATH=/var/www/board/index.html
        QUOTES_PATH=/var/lib/quote-board/quotes.txt

        : "''${GOOGLE_PUBLIC_URL:?GOOGLE_PUBLIC_URL not set}"

        TMP_QUOTES=""
        TMP_HTML=""
        cleanup() {
          rm -f "''${TMP_QUOTES:-}" "''${TMP_HTML:-}"
        }
        trap cleanup EXIT

        escape_html() {
          # & must be escaped first to avoid double-escaping the others.
          printf '%s' "$1" | sed -e 's/&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g' -e 's/"/\&quot;/g'
        }

        # Fetch the latest quotes from Google Drive into a temp file first.
        TMP_QUOTES=$(mktemp)
        echo "Fetching quotes from Google Drive..."
        curl -fsSL --max-time 30 "$GOOGLE_PUBLIC_URL" -o "$TMP_QUOTES"
        cat "$TMP_QUOTES" > "$QUOTES_PATH"
        echo "Downloaded quotes file ($(wc -l < "$QUOTES_PATH") lines)"

        RANDOM_LINE=$(shuf -n 1 "$QUOTES_PATH")
        NAME=$(printf '%s\n' "$RANDOM_LINE" | awk '{print $1}')
        if [[ ! "$NAME" =~ ^[A-Za-z]+$ ]]; then
          echo "Invalid quote author name: $NAME" >&2
          exit 1
        fi

        QUOTE=$(printf '%s\n' "$RANDOM_LINE" | awk '{$1=""; print $0}' | sed 's/^[ \t]*//')
        QUOTE_HTML=$(escape_html "$QUOTE")
        echo "Selected quote for name=$NAME"

        PHOTOS=(
          "/var/www/board/imgs/$NAME/$NAME"*.png
          "/var/www/board/imgs/$NAME/$NAME"*.jpg
          "/var/www/board/imgs/$NAME/$NAME"*.jpeg
        )
        PHOTO_COUNT=''${#PHOTOS[@]}
        echo "Found $PHOTO_COUNT photo(s) for $NAME"

        if [ "$PHOTO_COUNT" -eq 0 ]; then
          IMG_PATH="imgs/$NAME/''${NAME}1.png"
          echo "No photos found, using fallback: $IMG_PATH"
        else
          RANDOM_INDEX=$(( RANDOM % PHOTO_COUNT ))
          IMG_PATH="''${PHOTOS[$RANDOM_INDEX]#/var/www/board/}"
          echo "Selected photo: $IMG_PATH"
        fi
        IMG_PATH_HTML=$(escape_html "$IMG_PATH")

        TMP_HTML=$(mktemp)
        echo "Writing HTML to $HTML_OUTPUT_PATH"
        cat > "$TMP_HTML" << EOF
        <!DOCTYPE html>
        <html lang="en">
          <head>
            <meta charset="UTF-8">
            <meta name="viewport" content="width=device-width, initial-scale=1.0">
            <meta http-equiv="X-UA-Compatible" content="ie=edge">
            <title>Quote Board</title>
            <style>
            * { margin: 0; padding: 0; }

            html, body {
              width: 600px;
              height: 800px;
              overflow: hidden;
              font-family: Georgia, serif;
            }

            .photo-box {
              width: 600px;
              height: 560px;
              overflow: hidden;
              text-align: center;
              background: #000;
            }

            .profile {
              max-width: 600px;
              max-height: 560px;
              width: auto;
              height: auto;
              vertical-align: middle;
            }

            .quote-box {
              width: 600px;
              height: 240px;
              overflow: hidden;
              display: table;
            }

            .quote-text {
              display: table-cell;
              vertical-align: middle;
              text-align: center;
              font-size: 28px;
              font-weight: bold;
              padding: 16px 40px;
              line-height: 1.3;
            }
            </style>
          </head>
          <body>
            <div class="photo-box">
              <img class="profile" src="$IMG_PATH_HTML" alt="" />
            </div>
            <div class="quote-box">
              <p class="quote-text">$QUOTE_HTML</p>
            </div>
          </body>
        </html>
        EOF
        cat "$TMP_HTML" > "$HTML_OUTPUT_PATH"
      '';
      serviceConfig = quoteBoardSandbox // {
        Type = "oneshot";
        EnvironmentFile = config.age.secrets.board.path;
        ReadWritePaths = [ "/var/www/board" "/var/lib/quote-board" ];
      };
    };
  };

  # Push logs through home-server's write-only Caddy ingest proxy (:3101)
  # instead of unauthenticated Loki (:3100), which also exposes fleet queries.
  services.alloy = {
    hostLabel = "digdugdev";
    lokiUrl = "http://${common.tailscaleIp.homeServer}:${toString common.ports.loki_ingest}/loki/api/v1/push";
  };
}
