{ lib
, stdenv
, fetchPnpmDeps
, pnpmConfigHook
, pnpm
, nodejs_26
, hermes-agent
}:
let
  inherit (hermes-agent) version src;
in
stdenv.mkDerivation {
  pname = "hermes-webapp";
  inherit version src;

  pnpmDeps = fetchPnpmDeps {
    pname = "hermes-webapp";
    inherit version src pnpm;
    fetcherVersion = 4;
    prePnpmInstall = ''
      export NIX_NPM_REGISTRY=''${NIX_NPM_REGISTRY:-https://registry.npmjs.org/}
      export PATH=${nodejs_26}/bin:$PATH
    '';
    hash = "sha256-xTIR8dmv9h3YcxraJ4V++ew9wLYut/1ECBzUeY0bHMs=";
  };

  pnpmWorkspaces = [ "{./apps/desktop}..." ];
  ELECTRON_SKIP_BINARY_DOWNLOAD = 1;

  nativeBuildInputs = [
    nodejs_26
    pnpm
    pnpmConfigHook
  ];

  buildPhase = ''
    runHook preBuild
    node --input-type=module -e '
      import { buildWebapp } from "./scripts/build/webapp.mjs"
      await buildWebapp({ source: process.cwd(), workspace: process.cwd(), out: `''${process.env.TMPDIR}/webapp-product` })
    '
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    mkdir -p $out
    cp -r "$TMPDIR/webapp-product/." $out/
    runHook postInstall
  '';

  meta = {
    description = "Browser-hosted Desktop Webapp bundle for Hermes Agent";
    homepage = "https://github.com/NousResearch/hermes-agent";
    license = lib.licenses.mit;
  };
}
