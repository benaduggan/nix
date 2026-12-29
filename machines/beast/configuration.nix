# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).

{ config, lib, pkgs, common, nixpkgs-beast-pkgs, ... }:
let
  cudaPkg = nixpkgs-beast-pkgs.cudaPackages;
  cuda = cudaPkg.cudatoolkit;
  CUDA_PATH = cuda.outPath;
  CUDA_LDPATH = "${
      lib.concatStringsSep ":" [
        "/run/opengl-drivers/lib"
        "${cuda}/lib"
        "${cudaPkg.cudnn}/lib"
      ]
    }:${
      lib.makeLibraryPath [ nixpkgs-beast-pkgs.stdenv.cc.cc.lib cuda.lib ]
    }";
in
{
  imports =
    [
      # Include the results of the hardware scan.
      ./hardware-configuration.nix
      ../../modules/audiobookshelf.nix
      ../../modules/calibre-web.nix
      ./backups.nix
      ./immich
      ./llama-cpp
    ];

  # Bootloader.
  # boot.kernelPackages = nixpkgs-beast-pkgs.linuxPackages_6_12;
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.supportedFilesystems = [ "exfat" ];

  networking.hostName = "beast"; # Define your hostname.
  # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.

  systemd.sleep.settings.Sleep = {
    AllowSuspend = "no";
    AllowHibernation = "no";
    AllowHybridSleep = "no";
    AllowSuspendThenHibernate = "no";
  };

  services.systemWatchdog = {
    enable = true;
    disableNvmeApst = true;
    rootDiskProbe.timeout = "180s";
  };

  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  # Enable networking
  networking.networkmanager.enable = true;

  # Set your time zone.
  time.timeZone = "America/Denver";

  services = {
    flatpak.enable = true;
    xserver.enable = true;
    displayManager.gdm.enable = true;
    desktopManager.gnome.enable = true;
  };

  # Configure keymap in X11
  services.xserver.xkb = {
    layout = "us";
    variant = "";
  };

  # Enable CUPS to print documents.
  services.printing.enable = true;

  services.pipewire.enable = true;

  # Enable touchpad support (enabled default in most desktopManager).
  # services.xserver.libinput.enable = true;

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users = {
    bduggan = {
      isNormalUser = true;
      description = "ben";
      extraGroups = [ "networkmanager" "wheel" "podman" "docker" "audiobookshelf" "calibre-web" "jellyfin" ];
      openssh.authorizedKeys.keys = common.authorizedKeys;
      packages = with pkgs; [
        #  thunderbird
      ];
    };
  };

  services.displayManager.autoLogin.enable = true;
  services.displayManager.autoLogin.user = "bduggan";

  # Install firefox.
  programs.firefox.enable = true;

  programs.steam.enable = true;

  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment.variables = {
    _CUDA_PATH = CUDA_PATH;
    _CUDA_LDPATH = CUDA_LDPATH;
    XLA_FLAGS = "--xla_gpu_cuda_data_dir=${CUDA_PATH}";
  };

  environment.systemPackages = with pkgs; [
    cudaPkg.cudatoolkit
    cudaPkg.cudnn
    celluloid # Video Player
    gthumb # Image Viewer
    simple-scan # Scanning
    gnome-tweaks
  ];

  programs = {
    gnome-disks.enable = true;
  };

  # Exclude some default GNOME apps
  environment.gnome.excludePackages = with pkgs; [
    gnome-tour
    epiphany # web browser
  ];

  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };

  # List services that you want to enable:

  # Open ports in the firewall.
  # networking.firewall.allowedTCPPorts = [ ... ];
  # networking.firewall.allowedUDPPorts = [ ... ];
  # Or disable the firewall altogether.
  networking.firewall.enable = false;
  services.xserver.videoDrivers = [ "nvidia" ];
  hardware = {
    graphics = {
      enable = true;
      enable32Bit = true;
    };
    nvidia = {
      open = false;
      package = config.boot.kernelPackages.nvidiaPackages.production;
    };
    # nvidia-container-toolkit.enable = true;
  };

  services.jellyfin = {
    enable = true;
    openFirewall = true;
    dataDir = "/mnt/massive/jellyfin";
    cacheDir = "/mnt/massive/jellyfin/cache";
  };

  services.audiobookshelf = {
    enable = true;
    libraryDir = "/mnt/massive/books/audiobookshelf";
  };

  services.calibre-web = {
    enable = true;
    libraryDir = "/mnt/massive/books/calibre/cl";
  };

  systemd.services.jellyfin.serviceConfig.UMask = lib.mkForce "0027";
  systemd.services.audiobookshelf.serviceConfig.UMask = lib.mkForce "0027";
  systemd.services.calibre-web.serviceConfig.UMask = lib.mkForce "0027";

  services.sunshine = {
    enable = true;
    package = nixpkgs-beast-pkgs.sunshine;
    autoStart = false;
    capSysAdmin = true; # only needed for Wayland -- omit this when using with Xorg
    openFirewall = true;
  };

  # Sunshine's CUDA package wraps the binary in a shell script. The
  # privileged NixOS wrapper must target the ELF binary directly.
  security.wrappers.sunshine.source = lib.mkForce "${config.services.sunshine.package}/bin/.sunshine-wrapped";
  systemd.user.services.sunshine.environment.LD_LIBRARY_PATH =
    lib.makeLibraryPath [ nixpkgs-beast-pkgs.vulkan-loader ];

  virtualisation.podman = {
    enable = true;
    dockerCompat = true;
    defaultNetwork.settings.dns_enabled = true;
    dockerSocket.enable = true;
  };

  age.secrets.beastRunnerToken = {
    file = ../../secrets/beast-self-runner.age;
    mode = "400";
    owner = "root";
    group = "root";
  };

  # Yield CPU/IO to llama-cpp inference and desktop workloads, and cap memory
  # pressure so heavy builds never evict RAM-resident weights or prompt cache.
  nix = {
    daemonCPUSchedPolicy = "idle";
    daemonIOSchedClass = "idle";
  };
  systemd.services.nix-daemon.serviceConfig.MemoryHigh = "24G";

  systemd.tmpfiles.rules = [
    "d /mnt/massive/nix-cache-bduggan 0700 bduggan users -"
    "L /home/bduggan/.cache/nix - - - - /mnt/massive/nix-cache-bduggan"
    "d /mnt/massive/models/huggingface-hub 0700 bduggan users -"
    "d /home/bduggan/.cache/huggingface 0700 bduggan users -"
    "L /home/bduggan/.cache/huggingface/hub - - - - /mnt/massive/models/huggingface-hub"
  ];

  services.github-runners.nix-repo-beast = {
    enable = true;
    nodeRuntimes = [ "node24" ];
    extraLabels = [ "nix-beast" ];
    extraPackages = with pkgs; [ gh cachix ];
    extraEnvironment.XDG_CACHE_HOME = "/var/cache/github-runner/nix-repo-beast";
    serviceOverrides.CacheDirectory = [ "github-runner/nix-repo-beast" ];
    replace = true;
    tokenFile = config.age.secrets.beastRunnerToken.path;
    url = "https://github.com/benaduggan/nix";
  };
}
