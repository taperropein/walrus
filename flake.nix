{
  description = "WebAssembly Lightweight RUntime (Samsung)";

  inputs = {
    nixpkgs.url = "https://channels.nixos.org/nixpkgs-unstable/nixexprs.tar.zst";
    # https://discourse.nixos.org/t/get-nix-flake-to-include-git-submodule/30324/23
    # needed for vendored GCUtil among others
    self.submodules = true;
  };

  outputs = { self, nixpkgs, ...}@inputs :
  let
    supportedSystems = [
      "x86_64-linux"
      "aarch64-linux"
    ];
    forEachSupportedSystem =
      f:
      inputs.nixpkgs.lib.genAttrs supportedSystems (
        system:
        f {
          inherit system;
          pkgs = import nixpkgs { inherit system; };
        }
      );
  in
  {
    packages = forEachSupportedSystem (
      { pkgs, system } :
      {
        default = self.packages.${system}.walrus;
        walrus = pkgs.ccacheStdenv.mkDerivation {
          name = "walrus";
          src = ./.;
          separateDebugInfo = true;
          configureFlags = [
            "-DWALRUS_BUILD_SHARED_LIBS=ON"
          ];
          # unpack generates sources of the form /build/<hash>-source
          # when this is used as a C/C++ include path, it looks like: -I/build/<hash>-source/src/include
          # that defeats the caching
          postUnpack = ''
            ln -vs *-source source
          '';
          # after the cd, our pwd is guaranteed to be /build/source
          # no derivation hash leakage as long as no one uses realpath
          # the CCACHE_* config is also needed for some reason
          # idk why ccacheStdenv doesn't set them
          # or what to do if programs.ccache.cacheDir changes
          # ah well, I pinky promise I won't change it on my systems
          preConfigure = ''
            test -d ../source && cd ../source
            export CCACHE_DIR=/var/cache/ccache
            export CCACHE_UMASK=007
            export CCACHE_SLOPPINESS=random_seed
            export SOURCE_DATE_EPOCH=0
          '';
          buildInputs = with pkgs; [
            which
            cmake
            pkgconf
            ninja
            libuv
          ];
        };
        benchmarks = {
          scimark-fast = pkgs.stdenvNoCC.mkDerivation {
            name = "scimark-fast";
            src = ./test/scimark4;
            buildPhase = ''
              mkdir $out
              ls *.c | grep --invert-match _unopt.c | xargs --verbose emcc -O3 -funroll-loops -o $out/scimark4-fast.wasm
            '';
            buildInputs = with pkgs; [
              emscripten
            ];
          };
        };
      }
    );
    devShells = forEachSupportedSystem (
      { pkgs, system } : {
        default = pkgs.mkShell {
          packages = with pkgs; [
            clang
            emscripten
            wabt
            wasm
            wasm-tools
            wasmtime
            # for sqlite
            tcl
          ];
          # TODO map over all packages
          inputsFrom = [ self.packages.${system}.default ];
        };
      }
    );
  };
}
