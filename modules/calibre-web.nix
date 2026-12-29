{ config, lib, pkgs, ... }:

let
  cfg = config.services.calibre-web;
in
{
  options.services.calibre-web.libraryDir = lib.mkOption {
    type = lib.types.path;
    description = "Directory containing the Calibre library and metadata.db.";
    example = "/mnt/massive/books/calibre/cl";
  };

  config = lib.mkIf cfg.enable {
    services.calibre-web = {
      # Calibre-Web 0.6.27 caps SQLAlchemy below 2.1; nixpkgs ships 2.1.
      package = lib.mkDefault (pkgs.calibre-web.overridePythonAttrs (old: {
        pythonRelaxDeps = old.pythonRelaxDeps ++ [ "sqlalchemy" ];
      }));
      listen.ip = "0.0.0.0";
      options = {
        calibreLibrary = cfg.libraryDir;
        enableBookUploading = true;
      };
    };

    systemd.tmpfiles.settings."10-calibre-web".${cfg.libraryDir}.d = {
      mode = "0750";
      inherit (cfg) user group;
    };

    systemd.services.calibre-web = {
      unitConfig.RequiresMountsFor = [ cfg.libraryDir ];
      serviceConfig.ReadWritePaths = [
        "/var/lib/calibre-web"
        cfg.libraryDir
      ];
    };
  };
}
