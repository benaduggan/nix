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
  version = "13492-master";
  src = fetchFromGitHub {
    owner = "ggml-org";
    repo = "llama.cpp";
    rev = "4f883fdd5019aba8150589e18f897e3a35819aa2";
    hash = "sha256-SOBkuN1BphkLPBwghDMppOZig9t5yF8Gwa0fL5B0GMA=";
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
    "-DLLAMA_BUILD_NUMBER:STRING=13492"
    "-DLLAMA_BUILD_COMMIT:STRING=4f883fdd"
    "-DLLAMA_BUILD_UI:BOOL=FALSE"
    "-DLLAMA_USE_PREBUILT_UI:BOOL=FALSE"
  ];
})
