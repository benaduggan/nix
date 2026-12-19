{ pkgs, common, nixpkgs-beast-pkgs, ... }:
let
  llama-cpp-master = nixpkgs-beast-pkgs.callPackage ./package.nix {
    base = common.jacobiLegacy.pkgs.llama-cpp-cuda-latest;
  };
in
{
  services.llama-cpp = {
    enable = true;
    package = llama-cpp-master;
    settings = {
      host = "0.0.0.0";
      port = 8015;
      # Multi-model router with autoload enabled and max 1 loaded model so
      # switching presets cleanly evicts the active model instead of OOMing VRAM.
      models-max = 1;
      # Keep ctx-size, cache-type-v, batch-size, and ubatch-size inside each preset
      # so --moe-cache-fit can tune Qwen3.8-Flash-Next freely without global overrides.
      models-preset = pkgs.writeText "llama-cpp-models.ini" (builtins.readFile ./models.ini);
      n-gpu-layers = "all";
      ctx-checkpoints = 64;
      checkpoint-min-step = 0;
      cache-ram = 24576;
      jinja = true;
      flash-attn = "on";
      cache-type-k = "q8_0";
    };
  };

  systemd.services.llama-cpp = {
    unitConfig.RequiresMountsFor = [ "/mnt/massive" ];
    path = [ pkgs.ffmpeg ];
    environment.LLAMA_CACHE = "/var/cache/llama-cpp";
    serviceConfig = {
      CacheDirectory = "llama-cpp";
      LimitMEMLOCK = "infinity";
      ReadOnlyPaths = [ "/mnt/massive/models" "/opt/box/models" ];
    };
  };

  systemd.services.llama-cpp-preload = {
    description = "Warm-load Muse Glimmer 1.5 into llama-cpp router";
    wantedBy = [ "llama-cpp.service" ];
    after = [ "llama-cpp.service" ];
    partOf = [ "llama-cpp.service" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = pkgs.writeShellScript "llama-cpp-preload" ''
        set -euo pipefail
        for _ in $(seq 1 30); do
          if ${pkgs.curl}/bin/curl -sf http://127.0.0.1:8015/v1/models >/dev/null; then
            exec ${pkgs.curl}/bin/curl -sf -X POST http://127.0.0.1:8015/models/load \
              -H "Content-Type: application/json" \
              -d '{"model":"muse-glimmer-1.5-30b"}' >/dev/null
          fi
          sleep 1
        done
        exit 1
      '';
    };
  };
}
