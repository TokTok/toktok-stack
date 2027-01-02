{
  pkgs ? import <nixpkgs> { },
}:

#with pkgs.pkgsMusl;
with pkgs;

let
  inherit (haskell.lib.compose) justStaticExecutables;
  # Leave stock ghc9142 untouched so it comes from cache.nixos.org, and skip
  # haddock + profiling on the package set to save build time and Cachix space.
  hpkgs = pkgs.haskell.packages.ghc9142.override {
    packageSetConfig = _: super: {
      mkDerivation =
        args:
        super.mkDerivation (
          {
            doHaddock = false;
            enableLibraryProfiling = false;
          }
          // args
        );
    };
    overrides = import ./tools/workspace/haskell_overrides.nix { inherit pkgs; };
  };
in
{
  c2hs = justStaticExecutables hpkgs.c2hs;
  hspec-discover = justStaticExecutables hpkgs.hspec-discover;
  ghc = hpkgs.ghcWithPackages.override { installDocumentation = false; } (
    p: with p; [
      Diff
      JuicyPixels
      MonadRandom
      QuickCheck
      aeson
      aeson-pretty
      array
      async
      attoparsec
      base
      base16-bytestring
      base64-bytestring
      binary
      binary-conduit
      brick
      bytestring
      case-insensitive
      casing
      clock
      conduit
      conduit-extra
      containers
      cryptohash-sha1
      cryptohash-sha256
      data-binary-ieee754
      data-default-class
      data-fix
      deepseq
      directory
      edit-distance
      entropy
      exceptions
      expiring-cache-map
      extra
      file-embed
      filepath
      generic-arbitrary
      github
      groom
      happy-lib
      hashable
      hspec
      html
      http-client
      http-client-tls
      http-conduit
      http-media
      http-types
      insert-ordered-containers
      integer-gmp
      iproute
      language-c
      lens-family
      microlens
      microlens-mtl
      microlens-th
      monad-control
      monad-logger
      monad-parallel
      monad-validate
      mtl
      network
      optparse-applicative
      parallel
      pretty
      prettyprinter
      prettyprinter-ansi-terminal
      process
      qrcode-core
      quickcheck-instances
      quickcheck-text
      random
      recursion-schemes
      resourcet
      saltine
      scientific
      servant
      servant-server
      split
      sqlite-simple
      stm
      suspend
      tabular
      text
      text-zipper
      time
      timers
      transformers
      transformers-compat
      unix
      unliftio-core
      unordered-containers
      unwitch
      uuid
      uuid-types
      vector
      vty
      vty-crossplatform
      wai
      wai-cors
      wai-extra
      warp
      websockets
      word-wrap
      yaml
    ]
  );
}
