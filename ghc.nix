{
  pkgs ? import <nixpkgs> { },
}:

#with pkgs.pkgsMusl;
with pkgs;

let
  inherit (haskell.lib) doJailbreak markUnbroken overrideCabal;
  sqlcipherAmalgamation = pkgs.sqlcipher.overrideAttrs {
    pname = "sqlcipher-amalgamation";
    outputs = [ "out" ];
    buildFlags = [ "sqlite3.c" ];
    doCheck = false;
    installPhase = ''
      mkdir -p $out
      cp sqlite3.c sqlite3.h $out/
    '';
  };
  withSqlcipher =
    direct-sqlite:
    overrideCabal direct-sqlite (old: {
      postPatch =
        (old.postPatch or "")
        + ''
          cp ${sqlcipherAmalgamation}/sqlite3.h cbits/sqlite3.h
          { printf '%s\n' '#define _GNU_SOURCE 1' '#include <stdint.h>' \
              '#define SQLITE_HAS_CODEC 1' \
              '#define SQLITE_EXTRA_INIT sqlcipher_extra_init' \
              '#define SQLITE_EXTRA_SHUTDOWN sqlcipher_extra_shutdown' \
              '#define SQLITE_THREADSAFE 1' \
              '#define SQLITE_TEMP_STORE 2' \
              '#define SQLCIPHER_CRYPTO_OPENSSL 1'
            cat ${sqlcipherAmalgamation}/sqlite3.c; } > cbits/sqlite3.c
          sed -i 's/^library$/library\n  extra-libraries: crypto/' direct-sqlite.cabal
        '';
      configureFlags = (old.configureFlags or [ ]) ++ [
        "--extra-include-dirs=${pkgs.openssl.dev}/include"
        "--extra-lib-dirs=${pkgs.openssl.out}/lib"
      ];
    });
  hpkgs = haskellPackages.extend (
    self: super: { direct-sqlite = withSqlcipher super.direct-sqlite; }
  );
in
{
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
      # Broken in nixpkgs only for its version bounds.
      (doJailbreak (markUnbroken qrcode-core))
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
