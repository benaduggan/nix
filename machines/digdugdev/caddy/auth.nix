{ lib, ... }:
let
  users = {
    "benaduggan@gmail.com" = [ "authp/admin" "quote_board" "recipes" "williamson_recipes" ];
    "elliemduggan@gmail.com" = [ "quote_board" "recipes" "williamson_recipes" ];
    "bdugganrn@gmail.com" = [ "recipes" ];
    "cathirn@gmail.com" = [ "recipes" ];
    "mjandar@gmail.com" = [ "recipes" ];
    "matt.j.duggan@gmail.com" = [ "recipes" ];
    "ktaduggan@gmail.com" = [ "recipes" ];
    "kbduggan@gmail.com" = [ "recipes" ];
    "aduggan077@gmail.com" = [ "recipes" ];
    "dsbowman@gmail.com" = [ "recipes" ];
    "duggan.glenn@gmail.com" = [ "recipes" ];
    "dugganduo@gmail.com" = [ "recipes" ];
    "kwbauson@gmail.com" = [ ];
    "godofjava@gmail.com" = [ ];
    "rszemplinski22@gmail.com" = [ ];
    "fisherrjd@gmail.com" = [ ];

    "cindyalone@gmail.com" = [ "williamson_recipes" ];
    "wesncindy@gmail.com" = [ "williamson_recipes" ];
    "crittercatcherjoel@gmail.com" = [ "williamson_recipes" ];
    "abijoy00@gmail.com" = [ "williamson_recipes" ];
    "abbi.seifer@gmail.com" = [ "williamson_recipes" ];
    "becca.d.williamson@gmail.com" = [ "williamson_recipes" ];
    "rebeccahunt2026@gmail.com" = [ "williamson_recipes" ];
    "alexanderhunt1993@gmail.com" = [ "williamson_recipes" ];
  };

  userTransforms = lib.concatStringsSep "\n" (lib.mapAttrsToList
    (email: roles: ''
      transform user {
        match realm google
        match email ${email}
        ${lib.concatMapStringsSep "\n      " (role: "action add role ${role}") roles}
      }
    '')
    (lib.filterAttrs (_: roles: roles != [ ]) users));
in
{
  services.caddy = {
    globalConfig = ''
      security {
        oauth identity provider google {
          realm google
          driver google
          client_id {env.GOOGLE_CLIENT_ID}.apps.googleusercontent.com
          client_secret {env.GOOGLE_CLIENT_SECRET}
          scopes openid email profile
        }

        authentication portal auth_portal {
          crypto default token lifetime 3600
          crypto key sign-verify {env.JWT_SHARED_KEY}
          enable identity provider google
          cookie domain digdug.dev
          trust login redirect uri domain suffix digdug.dev path prefix /
          ui {
            links {
              "My Identity" "/whoami" icon "las la-user"
              "Vault" "https://vault.digdug.dev" icon "las la-shield-alt"
              "Recipes" "https://recipes.digdug.dev" icon "las la-utensils"
            }
          }

          transform user {
            match realm google
            action add role authp/user
          }

          ${userTransforms}
        }

        authorization policy admin_auth {
          set auth url https://auth.digdug.dev/oauth2/google
          crypto key verify {env.JWT_SHARED_KEY}
          allow roles authp/admin
          validate bearer header
          inject headers with claims
        }

        authorization policy google_auth {
          set auth url https://auth.digdug.dev/oauth2/google
          crypto key verify {env.JWT_SHARED_KEY}
          allow roles quote_board
          validate bearer header
          inject headers with claims
        }

        authorization policy recipes_auth {
          set auth url https://auth.digdug.dev/oauth2/google
          crypto key verify {env.JWT_SHARED_KEY}
          allow roles recipes authp/admin
          validate bearer header
          inject headers with claims
        }

        authorization policy williamson_recipes_auth {
          set auth url https://auth.digdug.dev/oauth2/google
          crypto key verify {env.JWT_SHARED_KEY}
          allow roles williamson_recipes authp/admin
          validate bearer header
          inject headers with claims
        }
      }
    '';

    virtualHosts."auth.digdug.dev".extraConfig = ''
      authenticate with auth_portal
      encode gzip
    '';
  };
}
