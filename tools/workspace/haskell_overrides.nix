# Shared Haskell package overrides for GHC 9.14.2 (host and Android cross).
{
  pkgs,
  openssl ? pkgs.openssl,
  linkSqlcipher ? true,
  libsodium ? null,
}:
let
  inherit (pkgs.haskell.lib)
    doJailbreak
    dontCheck
    markUnbroken
    overrideCabal
    ;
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
  sqlcipherDefines = pkgs.writeText "sqlcipher-defines.h" (
    pkgs.lib.concatStringsSep "\n" (
      pkgs.lib.optionals linkSqlcipher [
        "#define _GNU_SOURCE 1"
        "#include <stdint.h>"
      ]
      ++ [
        "#define SQLITE_HAS_CODEC 1"
        "#define SQLITE_EXTRA_INIT sqlcipher_extra_init"
        "#define SQLITE_EXTRA_SHUTDOWN sqlcipher_extra_shutdown"
        "#define SQLITE_THREADSAFE 1"
        "#define SQLITE_TEMP_STORE 2"
        "#define SQLCIPHER_CRYPTO_OPENSSL 1"
        ""
      ]
    )
  );
  withSqlcipher =
    direct-sqlite:
    overrideCabal direct-sqlite (old: {
      postPatch =
        (old.postPatch or "")
        + ''
          cp ${sqlcipherAmalgamation}/sqlite3.h cbits/sqlite3.h
          cat ${sqlcipherDefines} ${sqlcipherAmalgamation}/sqlite3.c > cbits/sqlite3.c
        ''
        + pkgs.lib.optionalString linkSqlcipher ''
          substituteInPlace direct-sqlite.cabal --replace-fail $'library\n' $'library\n  extra-libraries: crypto\n'
        '';
      configureFlags =
        (old.configureFlags or [ ])
        ++ [ "--extra-include-dirs=${openssl.dev}/include" ]
        ++ pkgs.lib.optional linkSqlcipher "--extra-lib-dirs=${openssl.out}/lib";
    });
in
self: super: {
  direct-sqlite = withSqlcipher super.direct-sqlite;
  # GHC can lose the result of a safe foreign call in a thunk that two
  # threads evaluate (https://gitlab.haskell.org/ghc/ghc/-/issues/28077).
  saltine =
    let
      base = if libsodium != null then super.saltine.override { inherit libsodium; } else super.saltine;
    in
    overrideCabal base (old: {
      postPatch =
        (old.postPatch or "")
        + ''
          grep -rl --include='*.hs' 'foreign import' src | xargs sed -i -z -E \
            's/(foreign import ccall)( "[a-z0-9_]+"\n +[a-z0-9_]+ *:: *C[A-Za-z]+\n)/\1 unsafe\2/g'
        '';
    });
  # Version 2.1.3 doesn't allow containers 0.8 from GHC 9.14 yet.
  config-ini = doJailbreak super.config-ini;
  lens-family = doJailbreak super.lens-family;
  lens-family-core = doJailbreak super.lens-family-core;
  # Broken in nixpkgs only for its version bounds.
  qrcode-core = doJailbreak (markUnbroken super.qrcode-core);
  # One of the tests needs an IPv6 address, which build sandboxes might not have.
  network = dontCheck super.network;
  # ECHSpec TLS 1.3 PSK/0RTT resumption tests flake on macOS CI runners.
  tls = dontCheck super.tls;
}
