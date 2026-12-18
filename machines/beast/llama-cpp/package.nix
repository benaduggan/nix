{ fetchFromGitHub, base }:
let
  keepFlag = f:
    let
      prefixes = [
        "-DCMAKE_CUDA_ARCHITECTURES"
        "-DLLAMA_BUILD_TESTS"
        "-DLLAMA_BUILD_NUMBER"
        "-DLLAMA_BUILD_COMMIT"
        "-DLLAMA_BUILD_WEBUI"
        "-DLLAMA_BUILD_UI"
        "-DLLAMA_USE_PREBUILT_UI"
      ];
    in
      !(builtins.any (p: builtins.substring 0 (builtins.stringLength p) f == p) prefixes);
in
base.overrideAttrs (old: {
  version = "13439-master";
  src = fetchFromGitHub {
    owner = "ggml-org";
    repo = "llama.cpp";
    rev = "3c7ab9acc22eb04a9bed6729c39138600eed5818";
    hash = "sha256-R/6k/kysi4EROgAw0IOYk2l2E3sL7RJ/l5B4TcsDF7Q=";
  };
  npmDeps = null;
  npmDepsHash = null;
  npmRoot = null;
  doCheck = false;
  postPatch = "";
  preConfigure = "";
  nativeBuildInputs = builtins.filter
    (drv:
      let n = drv.name or "";
      in !(builtins.match ".*(npm-config-hook|ctestCheckHook|nodejs).*" n != null))
    (old.nativeBuildInputs or [ ]);
  cmakeFlags = (builtins.filter keepFlag (old.cmakeFlags or [ ])) ++ [
    "-DCMAKE_CUDA_ARCHITECTURES:STRING=86"
    "-DLLAMA_BUILD_TESTS:BOOL=FALSE"
    "-DLLAMA_BUILD_NUMBER:STRING=13439"
    "-DLLAMA_BUILD_COMMIT:STRING=3c7ab9ac"
    "-DLLAMA_BUILD_UI:BOOL=FALSE"
    "-DLLAMA_USE_PREBUILT_UI:BOOL=FALSE"
  ];
})
