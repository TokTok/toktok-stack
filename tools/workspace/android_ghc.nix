# Android cross-GHC toolchains for Bazel.
# Reuses third_party/hatter's cross-GHC and TH iserv infrastructure against the
# workspace's pinned <nixpkgs> so store hashes match tools/workspace/cachix.nix.
{
  nixpkgs ? <nixpkgs>,
  hatter ? ../../third_party/hatter,
}:
let
  pkgs = import nixpkgs {
    config.allowUnfree = true;
    config.android_sdk.accept_license = true;
  };

  forArch =
    androidArch:
    let
      inherit
        (import (hatter + "/nix/lib.nix") {
          sources = {
            nixpkgs = pkgs.path;
          };
          inherit androidArch;
        })
        androidPkgs
        ;

      # Static PIC libsodium for cross-compiling Hackage saltine.
      libsodium = androidPkgs.libsodium.overrideAttrs (old: {
        dontDisableStatic = true;
        configureFlags = (old.configureFlags or [ ]) ++ [
          "--disable-shared"
          "--with-pic"
        ];
      });

      # Static libcrypto headers for cross-compiling SQLCipher in direct-sqlite.
      openssl = (androidPkgs.openssl.override { static = true; }).overrideAttrs (
        old:
        {
          configureFlags = (old.configureFlags or [ ]) ++ [
            "no-ktls"
            "no-tests"
          ];
        }
        // androidPkgs.lib.optionalAttrs androidPkgs.stdenv.hostPlatform.isAarch64 {
          configureScript = "./Configure linux-aarch64";
        }
      );

      crossDeps = import (hatter + "/nix/cross-deps.nix") {
        sources = {
          nixpkgs = pkgs.path;
        };
        inherit androidArch;
        hatterSrc = null;
        hpkgs = import ./haskell_overrides.nix {
          inherit pkgs libsodium openssl;
          linkSqlcipher = false;
        };
      };
      inherit (crossDeps) haskellPackages;
      inherit (haskellPackages.ghc) targetPrefix version;

      # Package set matching //third_party/haskell targets used by Android apps.
      ghcEnv = haskellPackages.ghcWithPackages (
        p: with p; [
          MonadRandom
          QuickCheck
          aeson
          base16-bytestring
          base64-bytestring
          casing
          clock
          cryptohash-sha1
          cryptohash-sha256
          data-binary-ieee754
          data-fix
          hashable
          lens-family
          monad-validate
          network
          prettyprinter
          qrcode-core
          quickcheck-instances
          random
          saltine
          scientific
          split
          sqlite-simple
          transformers-compat
          unordered-containers
          unwitch
          uuid-types
          vector
        ]
      );
    in
    # rules_haskell looks for tools without the target triple prefix. Cross
    # GHC omits runghc and hpc (only needed for Setup.hs and coverage).
    pkgs.runCommand "ghc-android-${androidArch}-${version}" { } ''
      mkdir -p $out/bin $out/lib
      for tool in ${ghcEnv}/bin/${targetPrefix}*; do
        ln -s "$tool" "$out/bin/''${tool##*/${targetPrefix}}"
      done
      for tool in runghc hpc; do
        ln -sf ${pkgs.coreutils}/bin/false $out/bin/$tool
      done
      ln -s ${ghcEnv}/lib/${targetPrefix}ghc-${version} $out/lib/ghc-${version}
    '';
in
{
  arm64 = forArch "aarch64";
  armv7 = forArch "armv7a";
}
