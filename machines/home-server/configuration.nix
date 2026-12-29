# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).

{ common, config, pkgs, ... }:

let
  obsidianVaultDir = "/home/${common.username}/syncthing/obsidian/mindmap";
  obsidianMcpImage = "ghcr.io/es617/obsidian-sync-mcp:v0.9.0";
  vaultUserCfg = config.users.users.${common.username};
  vaultUid = if vaultUserCfg.uid == null then 1000 else vaultUserCfg.uid;
  vaultGid = config.users.groups.${vaultUserCfg.group}.gid;
  vaultUidGid = "${toString vaultUid}:${toString vaultGid}";

  mkRecipesContainer = { mountName, port, publicBaseUrl, defaultAltitudeFt ? "5300" }: {
    # https://github.com/benaduggan/recipes
    image = "ghcr.io/benaduggan/recipes:2026-12-15.1";
    user = vaultUidGid;
    volumes = [
      "/home/${common.username}/containers/mounts/${mountName}:/data"
    ];
    environment = {
      NODE_ENV = "production";
      HOST = "0.0.0.0";
      PORT = toString port;
      DATA_DIR = "/data";
      TZ = "America/Denver";
      PUBLIC_BASE_URL = publicBaseUrl;
      DEFAULT_ALTITUDE_FT = defaultAltitudeFt;
      AI_MODEL = "openai/gpt-6-luna";
    };
    environmentFiles = [ config.age.secrets.recipes.path ];
    extraOptions = [
      "--network=host"
    ];
  };
in
{
  imports =
    [
      # Include the results of the hardware scan.
      ./hardware-configuration.nix
      ../../modules/vaultwarden-replication.nix
      ./caddy.nix
      ./hermes
      ./pebble-shim.nix
      ./terminus.nix
    ];

  # Bootloader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.loader.efi.efiSysMountPoint = "/boot";

  networking.hostName = "home-server"; # Define your hostname.
  networking.nameservers = [ "1.1.1.1" "1.0.0.1" ];

  age.secrets = {
    grafana.file = ../../secrets/grafana.age;

    n8n = {
      file = ../../secrets/n8n.age;
      mode = "0400";
      owner = "root";
      group = "root";
    };
    executor = {
      file = ../../secrets/executor.age;
      mode = "0400";
      owner = "root";
      group = "root";
    };
    obsidianMcp = {
      file = ../../secrets/obsidian-mcp.age;
      mode = "400";
      owner = "root";
      group = "root";
    };
    homeRunnerToken = {
      file = ../../secrets/home-self-runner.age;
      mode = "0400";
      owner = "root";
      group = "root";
    };
    harmonia = {
      file = ../../secrets/harmonia.age;
      mode = "400";
      owner = "root";
      group = "root";
    };
    recipes = {
      file = ../../secrets/recipes.age;
      mode = "400";
      owner = "root";
      group = "root";
    };
    obsidianAutocommitNtfy = {
      file = ../../secrets/obsidian-autocommit-ntfy.age;
      mode = "400";
      owner = "root";
      group = "root";
    };
  };
  # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.

  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  # Enable networking
  networking.networkmanager.enable = true;
  systemd.services.NetworkManager-wait-online.enable = false;

  # Set your time zone.
  time.timeZone = "America/Indiana/Indianapolis";

  # Enable the X11 windowing system.
  services.xserver.enable = false;

  # Enable the GNOME Desktop Environment.
  services.displayManager.gdm.enable = false;
  services.desktopManager.gnome.enable = false;

  # Configure keymap in X11
  services.xserver = {
    xkb.layout = "us";
    xkb.variant = "";
  };

  services.pipewire.enable = true;

  # Enable touchpad support (enabled default in most desktopManager).
  # services.xserver.libinput.enable = true;

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users."${common.username}" = {
    isNormalUser = true;
    description = "Benjamin Duggan";
    extraGroups = [ "networkmanager" "wheel" "podman" ];
    openssh.authorizedKeys.keys = common.authorizedKeys;
    packages = with pkgs; [
      #  firefox
      #  thunderbird
    ];
  };

  services.displayManager.autoLogin.enable = true;
  services.displayManager.autoLogin.user = common.username;

  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };

  systemd.tmpfiles.rules = [
    "d /home/${common.username}/syncthing/obsidian/mindmap/n8n-drop 0755 ${common.username} users -"
    "d /home/${common.username}/containers 0755 ${common.username} users -"
    "d /home/${common.username}/containers/mounts 0755 ${common.username} users -"
    "d /home/${common.username}/containers/mounts/recipes 0755 ${common.username} users -"
    "d /home/${common.username}/containers/mounts/recipes/uploads 0755 ${common.username} users -"
    "d /home/${common.username}/containers/mounts/recipes/backups 0755 ${common.username} users -"
    "d /home/${common.username}/containers/mounts/recipes-williamson 0755 ${common.username} users -"
    "d /home/${common.username}/containers/mounts/recipes-williamson/uploads 0755 ${common.username} users -"
    "d /home/${common.username}/containers/mounts/recipes-williamson/backups 0755 ${common.username} users -"
  ];

  services.vaultwardenReplication = {
    enable = true;
    role = "master";
    secretFile = ../../secrets/vaultwarden.age;
    archiveDir = common.homeServerVaultwardenArchiveDir;
    destinations = [
      {
        host = "bduggan-desktop";
        directory = common.desktopVaultwardenArchiveDir;
      }
      {
        host = "arden";
        directory = common.ardenVaultwardenArchiveDir;
      }
      {
        host = "bduggan-framework";
        directory = common.frameworkVaultwardenArchiveDir;
        required = false;
      }
    ];
    settings = {
      SENDS_ALLOWED = true;
      EMERGENCY_ACCESS_ALLOWED = true;
      ORG_EVENTS_ENABLED = true;
      SIGNUPS_VERIFY = true;
      INVITATIONS_ALLOWED = true;
      PASSWORD_ITERATIONS = 600000;
      PASSWORD_HINTS_ALLOWED = true;
    };
  };

  networking.firewall.enable = false;

  programs.ssh.knownHosts."github.com".publicKey =
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOMqqnkVzrm0SdG6UOoqKLsabgH5C9okWi0dh2l9GKJl";

  systemd.services = {
    greenhouse-service =
      let
        myPython = pkgs.python313.withPackages (p: with p; [
          requests
        ]);
      in
      {
        path = [ myPython ];
        wantedBy = [ "multi-user.target" ];
        script = ''python /home/bduggan/greenhouse-passthrough/server.py'';
      };

    obsidian-autocommit = {
      path = [ pkgs.git pkgs.openssh pkgs.curl ];
      script = ''
        set -euo pipefail
        export GIT_TERMINAL_PROMPT=0

        notify_failure() {
          local rc=$?
          if [[ $rc -ne 0 && -n "''${NTFY_TOKEN:-}" ]]; then
            curl -fsS --max-time 10 \
              -H "Authorization: Bearer $NTFY_TOKEN" \
              -H "Title: Obsidian sync failed" \
              -H "Tags: warning" \
              -d "obsidian-autocommit failed on home-server (exit $rc). Check: journalctl -u obsidian-autocommit -n 50" \
              "https://ntfy.digdug.dev/ben-phone" >/dev/null || true
          fi
        }
        trap notify_failure EXIT

        if [[ "$(git branch --show-current)" != "main" ]]; then
          echo "expected branch main" >&2
          exit 1
        fi

        git fetch origin main

        git_as_sync() {
          git -c user.name="home-server" -c user.email="${common.email}" "$@"
        }

        if git merge-base --is-ancestor FETCH_HEAD HEAD; then
          :
        elif git merge-base --is-ancestor HEAD FETCH_HEAD; then
          git_as_sync merge --ff-only --no-overwrite-ignore FETCH_HEAD
        else
          if [[ -n "$(git status --porcelain)" ]]; then
            echo "diverged from origin/main with uncommitted local changes" >&2
            exit 1
          fi
          merge_tree=$(git merge-tree --write-tree HEAD FETCH_HEAD)
          # merge-tree does not inspect ignored files in the working tree.
          git diff --no-renames --diff-filter=A --name-only -z HEAD "$merge_tree" |
            while IFS= read -r -d "" path; do
              ignored=$(git --literal-pathspecs ls-files --others --ignored --exclude-standard -- "$path")
              if [[ -n "$ignored" ]]; then
                printf "merge would overwrite an ignored local path at %q\n" "$path" >&2
                exit 1
              fi
              while [[ "$path" == */* ]]; do
                path="''${path%/*}"
                if [[ -e "$path" || -L "$path" ]] && [[ ! -d "$path" || -L "$path" ]] &&
                  git check-ignore --quiet -- "$path"; then
                  printf "merge would overwrite an ignored local path at %q\n" "$path" >&2
                  exit 1
                fi
              done
            done
          git_as_sync merge --no-edit --no-overwrite-ignore FETCH_HEAD
        fi

        git add -A
        if ! git diff --cached --quiet; then
          git_as_sync commit -m "auto: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
        fi

        if [[ "$(git rev-parse HEAD)" != "$(git rev-parse FETCH_HEAD)" ]]; then
          git push origin main
        fi
      '';
      serviceConfig = {
        User = common.username;
        Type = "oneshot";
        WorkingDirectory = "/home/${common.username}/syncthing/obsidian";
        EnvironmentFile = config.age.secrets.obsidianAutocommitNtfy.path;
      };
      startAt = "*:0/15";
    };
  };

  virtualisation.containers.registries.settings = {
    unqualified-search-registries = [ "docker.io" ];
  };
  virtualisation.podman = {
    enable = true;
    dockerCompat = true;
    defaultNetwork.settings.dns_enabled = true;
    dockerSocket.enable = true;
  };
  virtualisation.oci-containers = {
    backend = "podman";

    containers.homeassistant = {
      # https://github.com/home-assistant/core
      image = "ghcr.io/home-assistant/home-assistant:2026.12.2";
      volumes = [ "home-assistant:/config" ];
      environment.TZ = "US/Eastern";
      extraOptions = [
        "--network=host"
      ];
    };

    containers.n8n = {
      # https://github.com/n8n-io/n8n
      image = "docker.n8n.io/n8nio/n8n:2.50.16";
      volumes = [
        "n8n_data:/home/node/.n8n"
        "/home/${common.username}/syncthing/obsidian/mindmap/n8n-drop:/n8n-drop"
        "${pkgs.tzdata}/share/zoneinfo:/usr/share/zoneinfo:ro"
      ];
      environment = {
        TZ = "America/Denver";
        GENERIC_TIMEZONE = "America/Denver";
        N8N_EDITOR_BASE_URL = "https://n8n.digdug.dev";
        N8N_TEMPLATES_ENABLED = "true";
        N8N_HIRING_BANNER_ENABLED = "false";
        WEBHOOK_URL = "https://n8n.digdug.dev";
        N8N_RESTRICT_FILE_ACCESS_TO = "/n8n-drop";
      };
      environmentFiles = [ config.age.secrets.n8n.path ];
      extraOptions = [
        "--network=host"
      ];
    };
    containers.executor = {
      # https://github.com/UsefulSoftwareCo/executor
      image = "ghcr.io/rhyssullivan/executor-selfhost:v1.6.10";
      volumes = [
        "executor-data:/data"
        "${pkgs.tzdata}/share/zoneinfo:/usr/share/zoneinfo:ro"
      ];
      environment = {
        TZ = "America/Denver";
      };
      environmentFiles = [ config.age.secrets.executor.path ];
      extraOptions = [
        "--network=host"
      ];
    };

    # Two separate MCP integrations for the Obsidian vault. Point Executor at
    # http://127.0.0.1:8787/mcp for the read-only integration and
    # http://127.0.0.1:8788/mcp for the authoring integration.
    containers.obsidian-mcp-read = {
      # https://github.com/es617/obsidian-sync-mcp
      image = obsidianMcpImage;
      volumes = [
        "obsidian-mcp-read:/data"
        "${obsidianVaultDir}:/vault:ro"
        "${pkgs.tzdata}/share/zoneinfo:/usr/share/zoneinfo:ro"
      ];
      user = vaultUidGid;
      environment = {
        TZ = "America/Denver";
        DATA_DIR = "/data";
        VAULT_PATH = "/vault";
        VAULT_NAME = "mindmap";
        HOST = "127.0.0.1";
        PORT = "8787";
        READ_ONLY = "true";
      };
      environmentFiles = [ config.age.secrets.obsidianMcp.path ];
      extraOptions = [
        "--network=host"
        "--read-only"
        "--tmpfs=/tmp:rw,nosuid,nodev,size=64m"
        "--cap-drop=ALL"
        "--security-opt=no-new-privileges:true"
      ];
    };

    containers.obsidian-mcp-author = {
      image = obsidianMcpImage;
      volumes = [
        "obsidian-mcp-author:/data"
        "${obsidianVaultDir}:/vault"
        "${pkgs.tzdata}/share/zoneinfo:/usr/share/zoneinfo:ro"
      ];
      user = vaultUidGid;
      environment = {
        TZ = "America/Denver";
        DATA_DIR = "/data";
        VAULT_PATH = "/vault";
        VAULT_NAME = "mindmap";
        HOST = "127.0.0.1";
        PORT = "8788";
      };
      environmentFiles = [ config.age.secrets.obsidianMcp.path ];
      extraOptions = [
        "--network=host"
        "--read-only"
        "--tmpfs=/tmp:rw,nosuid,nodev,size=64m"
        "--cap-drop=ALL"
        "--security-opt=no-new-privileges:true"
      ];
    };

    containers.recipes = mkRecipesContainer {
      mountName = "recipes";
      port = 3110;
      publicBaseUrl = "https://recipes.digdug.dev";
      defaultAltitudeFt = "5300";
    };

    containers.recipes-williamson = mkRecipesContainer {
      mountName = "recipes-williamson";
      port = 3111;
      publicBaseUrl = "https://recipes.williamson.digdug.dev";
      defaultAltitudeFt = "0";
    };
  };

  services.alloy.lokiUrl = "http://localhost:${toString common.ports.loki}/loki/api/v1/push";

  systemd.services.grafana.serviceConfig.EnvironmentFile = config.age.secrets.grafana.path;
  services.grafana = {
    enable = true;
    settings = {
      security.allow_embedding = true;
      smtp.enabled = true;
      server = {
        domain = "grafana.ts.digdug.dev";
        http_port = common.ports.grafana;
        http_addr = "0.0.0.0";
      };
      security.secret_key = "$__env{GF_SECURITY_SECRET_KEY}";
    };
    provision = {
      enable = true;
      dashboards.settings.providers = [
        {
          name = "default";
          options.path = "${../../dashboards}";
          options.foldersFromFilesStructure = false;
        }
      ];
      datasources.settings.datasources = [
        {
          name = "Prometheus";
          type = "prometheus";
          access = "proxy";
          url = "http://localhost:${toString common.ports.prometheus}";
          isDefault = true;
        }
        {
          name = "Loki";
          type = "loki";
          access = "proxy";
          url = "http://localhost:${toString common.ports.loki}";
        }
      ];
    };
  };

  services.prometheus = {
    enable = true;
    port = common.ports.prometheus;
    scrapeConfigs = [
      {
        job_name = "Loki service";
        static_configs = [{
          targets = [ "127.0.0.1:${toString common.ports.loki}" ];
        }];
      }
      {
        job_name = "Unifi Manager";
        static_configs = [{
          targets = [ "bduggan-desktop:8080" ];
        }];
      }
      {
        job_name = "node";
        static_configs = [{
          targets = [
            "home-server:${toString common.ports.prometheus_node_exporter}"
            "arden:${toString common.ports.prometheus_node_exporter}"
            "bduggan-desktop:${toString common.ports.prometheus_node_exporter}"
            "bduggan-framework:${toString common.ports.prometheus_node_exporter}"
            "beast:${toString common.ports.prometheus_node_exporter}"
            "digdugdev:${toString common.ports.prometheus_node_exporter}"
          ];
        }];
        relabel_configs = [{
          source_labels = [ "__address__" ];
          regex = "([^:]+):\\d+";
          target_label = "instance";
        }];
      }
      {
        job_name = "greenhouse";
        scrape_interval = "60s";
        static_configs = [{
          targets = [ "localhost:7000" ];
        }];
      }
      {
        job_name = "circuit";
        scrape_interval = "60s";
        static_configs = [{
          targets = [ "192.168.0.216" ];
        }];
      }
      {
        job_name = "ellie-office-temp-hmd";
        scrape_interval = "60s";
        static_configs = [{
          targets = [ "192.168.1.156" ];
        }];
      }
    ];
  };

  services.loki = {
    enable = true;
    configuration = {
      server.http_listen_port = common.ports.loki;
      auth_enabled = false;
      ingester = {
        lifecycler = {
          address = "127.0.0.1";
          ring = {
            kvstore = {
              store = "inmemory";
            };
            replication_factor = 1;
          };
        };
        chunk_idle_period = "1h";
        max_chunk_age = "1h";
        chunk_target_size = 999999;
        chunk_retain_period = "30s";
      };

      schema_config = {
        configs = [{
          from = "2022-06-06";
          store = "tsdb";
          object_store = "filesystem";
          schema = "v13";
          index = {
            prefix = "index_";
            period = "24h";
          };
        }];
      };

      storage_config = {
        tsdb_shipper = {
          active_index_directory = "/var/lib/loki/tsdb-index";
          cache_location = "/var/lib/loki/tsdb-cache";
        };

        filesystem = {
          directory = "/var/lib/loki/chunks";
        };
      };

      limits_config = {
        reject_old_samples = true;
        reject_old_samples_max_age = "168h";
      };

      table_manager = {
        retention_deletes_enabled = true;
        retention_period = "720h";
      };

      compactor = {
        working_directory = "/var/lib/loki";
        compactor_ring = {
          kvstore = {
            store = "inmemory";
          };
        };
      };
      query_scheduler.max_outstanding_requests_per_tenant = 32768;
      querier.max_concurrent = 16;
    };
  };

  services._3proxy.enable = true;

  services.systemWatchdog.enable = true;

  services.harmonia.cache = {
    enable = true;
    signKeyPaths = [ config.age.secrets.harmonia.path ];
    settings = {
      bind = "[::]:${toString common.ports.harmonia}";
      enable_compression = true;
      priority = 30;
      workers = 8;
    };
  };

  services.github-runners = {
    nix-repo = {
      enable = true;
      nodeRuntimes = [ "node24" ];
      extraLabels = [ "nix" ];
      extraPackages = with pkgs; [ gh cachix ];
      extraEnvironment.XDG_CACHE_HOME = "/var/cache/github-runner/nix-repo";
      serviceOverrides.CacheDirectory = [ "github-runner/nix-repo" ];
      replace = true;
      tokenFile = config.age.secrets.homeRunnerToken.path;
      url = "https://github.com/benaduggan/nix";
    };
  };

  services.ntfy-sh = {
    enable = true;
    settings = {
      base-url = "https://ntfy.digdug.dev";
      listen-http = "0.0.0.0:9090";
      enable-login = true;
      auth-default-access = "deny-all";
      behind-proxy = true;
      enable-metrics = true;
      log-level = "debug";
    };
  };

  services.syncthing = {
    enable = true;
    user = common.username;
    dataDir = "/home/${common.username}/syncthing";
    configDir = "/home/${common.username}/.config/syncthing";
    openDefaultPorts = true;
    guiAddress = "0.0.0.0:8384";
    settings = {
      devices = {
        "phone" = {
          id = "MAJ6RQC-K47DOEI-HLAJQ27-MHLLNV6-OCAAU6G-EBMC5NM-W6BPBYX-3Z5NPQ7";
          name = "phone";
        };
        "desktop" = {
          id = "KRAFMTC-RRLF62O-RIK7NBR-CPATD7L-BKP776D-O7XJEG5-3P7PZCA-DJQVUA7";
          name = "desktop";
        };
        "magic-mbp" = {
          id = "4RSZHH5-KOJ7HCH-DTIEVJO-ITKGEAM-E5NM3FU-ASKUGVI-3QDLJ6S-PXG2GQ4";
          name = "magic-mbp.local";
        };
        "paper-mbp" = {
          id = "V4FOSHI-XYZ5P6W-QWLLEP3-RJ6VAGB-5GCZ3BU-A2NWWWE-LWDZIBM-HOASUAF";
          name = "paper.local";
        };
        "framework" = {
          id = "2COA4XH-IQPAPYO-JPHLX35-L2HC4WC-XR5VQSX-RKA4RL3-VA6FPUW-445HRQL";
          name = "bduggan-framework";
        };
      };
      folders = {
        "obsidian" = {
          path = "/home/${common.username}/syncthing/obsidian";
          devices = [ "magic-mbp" "desktop" "phone" "framework" "paper-mbp" ];
          ignorePatterns = [
            ".git/"
            ".obsidian/"
            "**/.git/**"
            "**/.obsidian/**"
          ];
        };
      };
    };
  };

  services.wyoming.faster-whisper = {
    # package = pkgs.wyoming-faster-whisper;  # default, rarely need to override

    servers = {
      "default" = {
        enable = true;

        # Model selection - pick one:
        # tiny-int8 (default), tiny, base-int8, small-int8, medium-int8
        # distil-small.en, distil-medium.en, distil-large-v2/v3 (English only, fast)
        # large-v3, turbo (best quality, need more resources)
        model = "small-int8"; # good balance of speed/accuracy

        # Device: "cpu" or "cuda"
        # CUDA on NixOS can be painful - start with cpu
        device = "cpu";

        # URI for Home Assistant to connect to
        uri = "tcp://0.0.0.0:10300";

        # Language - use "en" for English, "auto" for auto-detect
        language = "en";

        # Beam size - higher = more accurate, slower. Default is fine.
        # beamSize = 5;

        # Optional initial prompt to guide transcription
        # initialPrompt = "Turn on the lights";

        # Use HuggingFace transformers models instead (requires useTransformers = true)
        # useTransformers = true;
        # model = "openai/whisper-tiny.en";

        # Extra CLI args if needed
        # extraArgs = [ "--debug" ];
      };
    };
  };

  services.wyoming.piper.servers."default" = {
    enable = true;
    uri = "tcp://0.0.0.0:10200";

    # Voice model - downloads automatically
    # Browse voices at: https://rhasspy.github.io/piper-samples/
    voice = "en_US-amy-low"; # decent quality, not too slow

    # Other options:
    # voice = "en_US-amy-low";      # faster, lower quality
    # voice = "en_US-ryan-high";    # slower, better quality
    # voice = "en_US-lessac-medium"; # decent quality, not too slow
    # voice = "en_GB-alba-medium";  # British accent
  };

}
